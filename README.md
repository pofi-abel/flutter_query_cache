# flutter\_query\_cache (Riverpod)

A tiny, fast, and dependency-light server-state manager for Flutter apps. It brings the core ergonomics of React Query/SWR—caching, stale-while-revalidate, retries, background refetch, optimistic mutations, and simple infinite lists—on top of Riverpod.

Works with any HTTP client (Dio, http, Chopper, GraphQL, etc.). No codegen is required.

-----

## Table of Contents 

  * [Features](https://www.google.com/search?q=%23features)
  * [Installation](https://www.google.com/search?q=%23installation)
  * [Quick Start](https://www.google.com/search?q=%23quick-start)
  * [Core Concepts](https://www.google.com/search?q=%23core-concepts)
  * [Usage](https://www.google.com/search?q=%23usage)
      * [1) Queries with QueryBuilder](https://www.google.com/search?q=%231-queries-with-querybuilder)
      * [2) Mutations with MutationBuilder (Optimistic Updates)](https://www.google.com/search?q=%232-mutations-with-mutationbuilder-optimistic-updates)
      * [3) Infinite Lists with InfiniteQueryBuilder](https://www.google.com/search?q=%233-infinite-lists-with-infinitequerybuilder)
      * [4) Manual Invalidation & Cache Access](https://www.google.com/search?q=%234-manual-invalidation--cache-access)
      * [5) App Lifecycle Refetch (QueryCacheAppScope)](https://www.google.com/search?q=%235-app-lifecycle-refetch-querycacheappscope)
  * [Configuration](https://www.google.com/search?q=%23configuration)
      * [QueryOptions](https://www.google.com/search?q=%23queryoptions)
      * [Global Defaults](https://www.google.com/search?q=%23global-defaults)
      * [Key Semantics](https://www.google.com/search?q=%23key-semantics)
  * [API Reference](https://www.google.com/search?q=%23api-reference)
      * [QueryClient](https://www.google.com/search?q=%23queryclient)
      * [QueryBuilder\<T\>](https://www.google.com/search?q=%23querybuilder%3Ct%3E)
      * [MutationBuilder\<TData, TVars\>](https://www.google.com/search?q=%23mutationbuilder%3Ctdata-tvars%3E)
      * [InfiniteQueryBuilder\<TItem, TCursor\>](https://www.google.com/search?q=%23infinitequerybuilder%3Ctitem-tcursor%3E)
      * [QueryCacheAppScope](https://www.google.com/search?q=%23querycacheappscope)
      * [WidgetRef Extensions](https://www.google.com/search?q=%23widgetref-extensions)
  * [Recipes](https://www.google.com/search?q=%23recipes)
      * [Dio + Pagination Cursor](https://www.google.com/search?q=%23dio--pagination-cursor)
      * [Dependent Queries](https://www.google.com/search?q=%23dependent-queries)
      * [Prefetching](https://www.google.com/search?q=%23prefetching)
      * [Keep Previous Data During Refetch](https://www.google.com/search?q=%23keep-previous-data-during-refetch)
  * [Best Practices & Gotchas](https://www.google.com/search?q=%23best-practices--gotchas)
  * [FAQ](https://www.google.com/search?q=%23faq)
  * [Contributing](https://www.google.com/search?q=%23contributing)
  * [License](https://www.google.com/search?q=%23license)
  * [Full Example (Copy-Paste)](https://www.google.com/search?q=%23full-example-copy-paste)

-----

## Features

  * ⚡️ **Cache + Stale-While-Revalidate** with `staleTime` and `cacheTime`
  * ♻️ **Retries** with delay/backoff control
  * 🔁 **Background Refetch** on app focus/resume and reconnect (configurable)
  * ⏱ **Polling** via `refetchInterval`
  * 🧠 **Optimistic Updates** with rollback on failure
  * 📜 **Infinite List primitives** (cursor or page-based)
  * 🧩 **Riverpod-native Provider\<QueryClient\>** and handy extensions
  * 🗝 **Stable keys** with list/prefix invalidation (namespace your caches\!)
  * 🛡 No reflection, no codegen, no magic

-----

## Installation

Add to `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.5.1
  # Add this package once published:
  flutter_query_cache: ^0.1.0
```

Import:

```dart
import 'package:flutter_query_cache/flutter_query_cache.dart';
```

Wrap your app with Riverpod’s `ProviderScope` and the package’s `QueryCacheAppScope`:

```dart
void main() {
  runApp(
    const ProviderScope(
      child: QueryCacheAppScope(
        child: MyApp(),
      ),
    ),
  );
}
```

-----

## Quick Start

```dart
class TodosPage extends ConsumerWidget {
  const TodosPage({super.key});

  Future<List<Todo>> _fetchTodos() async {
    final res = await dio.get('/todos');
    return (res.data as List).map((e) => Todo.fromJson(e)).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return QueryBuilder<List<Todo>>(
      // Keys can be strings, numbers, or lists (recommended)
      ['todos', {'userId': 1}],
      _fetchTodos,
      options: const QueryOptions(
        staleTime: Duration(minutes: 2),
        refetchOnFocus: true,
      ),
      builder: (context, snap, refetch) {
        if (snap.isLoading && snap.data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.isError) {
          return Center(
            child: Text('Error: ${snap.error}'),
          );
        }

        final todos = snap.data!;
        return RefreshIndicator(
          onRefresh: refetch,
          child: ListView.builder(
            itemCount: todos.length,
            itemBuilder: (_, i) => ListTile(title: Text(todos[i].title)),
          ),
        );
      },
    );
  }
}
```

-----

## Core Concepts

  * **Query key**: A unique identifier for a piece of server state. Prefer a List key (e.g., `['todos', {'userId': 1}]`) for stable, namespaced keys.
  * **Stale vs. fresh**: Data newer than `staleTime` is considered fresh and will be served immediately without refetch; otherwise it triggers a background refetch.
  * **Cache eviction**: Unused entries are removed after `cacheTime`.
  * **Invalidation**: Manually remove entries by key or prefix to trigger refetches on listeners.
  * **Refetch triggers**: On mount, on app resume (focus), on reconnect, or via polling.
  * **Optimistic updates**: Apply a UI change first; rollback if the mutation fails.

-----

## Usage

### 1\) Queries with QueryBuilder

```dart
QueryBuilder<User>(
  ['user', userId],
  () async => api.getUser(userId),
  options: const QueryOptions(
    staleTime: Duration(minutes: 5),
    cacheTime: Duration(minutes: 30),
    refetchOnMount: true,
    refetchOnFocus: true,      // triggers on app resume
    refetchOnReconnect: true,  // call notifyOnline() when connectivity is restored
    retryCount: 2,
    retryDelay: Duration(milliseconds: 800),
    refetchInterval: null,     // set to Duration(...) to enable polling
    enabled: true,             // false -> won't fetch until true
    keepPreviousDataOnRefetch: true,
  ),
  builder: (context, snap, refetch) {
    if (snap.isLoading && snap.data == null) return const Loading();
    if (snap.isError) return ErrorView(error: snap.error);
    return UserView(user: snap.data!, onRefresh: refetch);
  },
);
```

**Notes**

  * When `keepPreviousDataOnRefetch` is true, refetching will set `isRefetching=true` and keep previous data in place to avoid UI flicker.

-----

### 2\) Mutations with MutationBuilder (Optimistic Updates)

```dart
MutationBuilder<Todo, Todo>(
  (todo) async => api.updateTodo(todo), // mutationFn
  onMutate: (client, todo) {
    // optimistic update: patch the cache synchronously
    final key = ['todos'];
    final prev = client.getData<List<Todo>>(key) ?? [];
    client.setData<List<Todo>>(key, [
      for (final t in prev) if (t.id == todo.id) todo else t
    ]);

    // rollback function in case mutation fails
    return () {
      client.setData<List<Todo>>(key, prev);
    };
  },
  onSuccess: (data, vars) {
    // optionally invalidate to refetch from server
    // ref.read(queryClientProvider).invalidate(['todos']);
  },
  onError: (err, vars) {
    // already rolled back; show a toast/snackbar here if you like
  },
  onSettled: () {
    // called on both success and error
  },
  builder: (context, state, mutate) {
    return ElevatedButton(
      onPressed: state.isPending ? null : () => mutate(todo.copyWith(done: true)),
      child: state.isPending ? const CircularProgressIndicator() : const Text('Mark done'),
    );
  },
);
```

-----

### 3\) Infinite Lists with InfiniteQueryBuilder

```dart
InfiniteQueryBuilder<Post, String>(
  ['feed', 'home'],
  (cursor) async {
    final res = await api.fetchFeed(cursor: cursor);
    return InfinitePage<Post, String>(
      items: res.items,
      nextCursor: res.nextCursor,
      hasMore: res.hasMore,
    );
  },
  builder: (context, state, loadMore, refetch) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.isError) return Center(child: Text('Error: ${state.error}'));

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        final atEnd = n.metrics.pixels >= (n.metrics.maxScrollExtent - 200);
        if (atEnd && state.hasMore) loadMore();
        return false;
      },
      child: RefreshIndicator(
        onRefresh: refetch,
        child: ListView.builder(
          itemCount: state.items.length + (state.hasMore ? 1 : 0),
          itemBuilder: (context, i) {
            if (i >= state.items.length) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final post = state.items[i];
            return ListTile(title: Text(post.title));
          },
        ),
      ),
    );
  },
);
```

The first page is cached automatically under your key (the list of items). Subsequent pages are kept in widget state. If you want full persistence of all pages, you can also push them into the QueryClient as you load.

-----

### 4\) Manual Invalidation & Cache Access

Use the `WidgetRef` extensions:

```dart
// Invalidate a single key:
ref.invalidateQuery(['user', userId]);

// Invalidate a namespace (prefix):
ref.invalidateQuery(['todos']); // clears ['todos', ...] variants too

// Read cached data (nullable):
final cached = ref.getCachedData<List<Todo>>(['todos']);
```

Or operate on the `QueryClient` directly:

```dart
final client = ref.read(queryClientProvider);
client.setData(['settings'], settings);
client.updateData<Settings>(['settings'], (cur) => (cur ?? Settings()).copyWith(darkMode: true));
client.invalidate(['settings']);
```

-----

### 5\) App Lifecycle Refetch (QueryCacheAppScope)

Wrap your app with `QueryCacheAppScope` to automatically emit a focus event on `AppLifecycleState.resumed`:

```dart
const ProviderScope(
  child: QueryCacheAppScope(
    child: MyApp(),
  ),
);
```

When connectivity is restored, call:

```dart
ref.read(queryClientProvider).notifyOnline();
```

Any mounted `QueryBuilder` with `refetchOnFocus` / `refetchOnReconnect` enabled will refetch.

-----

## Configuration

### QueryOptions

```dart
class QueryOptions {
  final Duration staleTime;          // fresh window (default: 2 minutes)
  final Duration cacheTime;          // eviction after unused (default: 10 minutes)
  final int retryCount;              // default: 2
  final Duration retryDelay;          // default: 800ms
  final bool refetchOnMount;          // default: true
  final bool refetchOnFocus;          // default: true
  final bool refetchOnReconnect;      // default: true
  final Duration? refetchInterval;    // polling; null disables
  final bool enabled;                 // default: true
  final bool keepPreviousDataOnRefetch; // default: true
}
```

### Global Defaults

Set once, override per query:

```dart
void main() {
  QueryClient.defaults = const QueryOptions(
    staleTime: Duration(minutes: 1),
    cacheTime: Duration(minutes: 20),
    retryCount: 3,
  );

  runApp(const ProviderScope(child: QueryCacheAppScope(child: MyApp())));
}
```

### Key Semantics

  * Keys are normalized to a stable string internally.
  * Prefer `List` keys for namespacing and easy prefix invalidation:
      * `['todos']`
      * `['todos', {'userId': 1}]`
      * `['post', postId]`
      * `invalidate(['todos'])` will also clear any key whose normalized form starts with `['todos']`.

-----

## API Reference

### QueryClient

Accessible via `ref.read(queryClientProvider)`.

  * `T? getData<T>(Object key)`
  * `bool isStale(Object key, Duration stale)`
  * `Future<T> fetchQuery<T>(Object key, Future<T> Function() fetcher, { QueryOptions? options })`
  * `void setData<T>(Object key, T data, { QueryOptions? options })`
  * `void updateData<T>(Object key, T Function(T? current) updater, { QueryOptions? options })`
  * `void invalidate(Object keyOrPrefix)` — removes matching entries & notifies listeners
  * `Stream<String> watch()` — invalidation & lifecycle events
  * `void notifyAppResumed()` — triggers `__app_focus__` event
  * `void notifyOnline()` — triggers `__online__` event
  * `void dispose()`

### QueryBuilder\<T\>

Builder widget for performing a query:

```dart
QueryBuilder<T>(
  Object keyRef,
  Future<T> Function() fetcher, {
  QueryOptions? options,
  required Widget Function(BuildContext, QuerySnapshot<T>, Future<void> Function() refetch) builder,
})
```

`QuerySnapshot<T>`:

  * `bool isLoading`
  * `bool isError`
  * `bool isRefetching` (true when keeping previous data)
  * `T? data`
  * `Object? error`

### MutationBuilder\<TData, TVars\>

```dart
MutationBuilder<TData, TVars>(
  Future<TData> Function(TVars vars) mutationFn, {
  RollbackFn Function(QueryClient client, TVars vars)? onMutate, // optimistic; returns rollback
  void Function(TData data, TVars vars)? onSuccess,
  void Function(Object error, TVars vars)? onError,
  void Function()? onSettled,
  required Widget Function(BuildContext, MutationState<TData>, void Function(TVars) mutate) builder,
})
```

`MutationState<TData>`:

  * `bool isPending`
  * `Object? error`
  * `TData? data`

`typedef RollbackFn = void Function();`

### InfiniteQueryBuilder\<TItem, TCursor\>

```dart
InfiniteQueryBuilder<TItem, TCursor>(
  Object keyRef,
  Future<InfinitePage<TItem, TCursor>> Function(TCursor? cursor) fetchPage, {
  QueryOptions? options,
  required Widget Function(
    BuildContext,
    InfiniteQueryState<TItem>,
    Future<void> Function() loadMore,
    Future<void> Function() refetch,
  ) builder,
})
```

`InfinitePage<TItem, TCursor>`:

  * `List<TItem> items`
  * `TCursor? nextCursor`
  * `bool hasMore`

`InfiniteQueryState<TItem>`:

  * `bool isLoading`
  * `bool isError`
  * `List<TItem> items`
  * `Object? error`
  * `bool hasMore`

### QueryCacheAppScope

Widget that listens to app lifecycle and notifies the `QueryClient` of resumed (focus) events.

`const QueryCacheAppScope({ required Widget child })`

### WidgetRef Extensions

```dart
extension QueryClientX on WidgetRef {
  QueryClient get queryClient;      // same as read(queryClientProvider)
  void invalidateQuery(Object keyOrPrefix);
  T? getCachedData<T>(Object key);
}
```

-----

## Recipes

### Dio + Pagination Cursor

```dart
Future<InfinitePage<Post, String>> fetchFeed(String? cursor) async {
  final res = await dio.get('/feed', queryParameters: {'cursor': cursor});
  return InfinitePage<Post, String>(
    items: (res.data['items'] as List).map((e) => Post.fromJson(e)).toList(),
    nextCursor: res.data['nextCursor'],
    hasMore: res.data['hasMore'] == true,
  );
}
```

### Dependent Queries

```dart
final userIdProvider = StateProvider<int?>((_) => null);

QueryBuilder<User>(
  ['user', ref.watch(userIdProvider)],
  () => api.getUser(ref.read(userIdProvider)!),
  options: QueryOptions(
    enabled: ref.watch(userIdProvider) != null, // don't fetch until set
  ),
  builder: ...
);
```

### Prefetching

```dart
final client = ref.read(queryClientProvider);
await client.fetchQuery(['post', id], () => api.getPost(id));
// Later, `QueryBuilder(['post', id], ...)` will serve instantly if still fresh.
```

### Keep Previous Data During Refetch

```dart
QueryBuilder<List<Item>>(
  ['items', page],
  () => api.getItems(page),
  options: const QueryOptions(keepPreviousDataOnRefetch: true),
  builder: (context, snap, refetch) {
    // use snap.isRefetching to show a subtle “updating…” state
  },
);
```

-----

## Best Practices & Gotchas

  * **Always use list keys** for stability and flexible invalidation: `['resource', params]`.
  * **Namespace your cache**: `['todos']`, `['todos', userId]`, `['todos', {'filter': 'done'}]`.
  * **Avoid key collisions**: changing the shape of a list key changes its normalized string—good for isolation.
  * **Handle errors**: `snap.isError` exposes the thrown error; show a user message and an action to retry via `refetch()`.
  * **Dispose automatically**: `QueryClient` is tied to the Riverpod provider and disposed with it. Don’t store it globally outside Riverpod unless you also dispose it.
  * **Connectivity**: Call `ref.read(queryClientProvider).notifyOnline()` when your connectivity listener reports back online to trigger reconnect refetches.
  * **Polling**: Use `refetchInterval` sparingly; server push or sockets are better when possible.
  * **Cache vs. State**: Infinite queries cache only the first page by default. Persist more if needed via `setData`.

-----

## FAQ

**Q: Is this a replacement for Riverpod state management?**
A: No. This is for server state (data that lives on a server). It pairs perfectly with Riverpod for local/UI state.

**Q: How do I clear everything from the cache?**
A: Invalidate a broad prefix you control (e.g., `invalidate([''])`) or track your own namespaces and invalidate them.

**Q: Can I share the cache across app restarts?**
A: This implementation is in-memory. You can serialize snapshots via `getData` and restore with `setData` in your own persistence layer if needed.

**Q: Does it dedupe in-flight requests?**
A: Not yet. You can add a simple in-flight map in `QueryClient.fetchQuery` if your app needs strict deduplication.

-----

## Contributing

Issues and PRs welcome\!

Focus areas:

  * In-flight deduplication (per key)
  * Cache persistence adapter
  * DevTools (simple inspector)
  * Retry strategy customization (exponential backoff)

-----

## License

MIT © You

-----

## Full Example (Copy-Paste)

```dart
class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: const HomePage());
  }
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<List<Todo>> _fetch(WidgetRef ref) async {
    final res = await dio.get('/todos');
    return (res.data as List).map((e) => Todo.fromJson(e)).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Todos')),
      body: QueryBuilder<List<Todo>>(
        ['todos'],
        () => _fetch(ref),
        options: const QueryOptions(staleTime: Duration(minutes: 2)),
        builder: (context, snap, refetch) {
          if (snap.isLoading && snap.data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.isError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Error: ${snap.error}'),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: refetch, child: const Text('Retry')),
                ],
              ),
            );
          }

          final todos = snap.data!;
          return ListView(
            children: [
              for (final t in todos) ListTile(title: Text(t.title)),
              MutationBuilder<Todo, Todo>(
                (todo) => dio.put('/todos/${todo.id}', data: todo.toJson()).then((r) => Todo.fromJson(r.data)),
                onMutate: (client, todo) {
                  final key = ['todos'];
                  final prev = client.getData<List<Todo>>(key) ?? [];
                  client.setData<List<Todo>>(key, [
                    for (final x in prev) if (x.id == todo.id) todo else x
                  ]);
                  return () => client.setData<List<Todo>>(key, prev);
                },
                onSettled: () {
                  // Optionally ensure freshness
                  ref.invalidateQuery(['todos']);
                },
                builder: (context, m, mutate) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: ElevatedButton(
                      onPressed: m.isPending ? null : () {
                        final first = todos.first.copyWith(done: true);
                        mutate(first);
                      },
                      child: m.isPending
                          ? const CircularProgressIndicator()
                          : const Text('Mark first as done (optimistic)'),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
```
