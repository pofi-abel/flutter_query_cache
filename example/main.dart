import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_query_cache/flutter_query_cache.dart';

void main() {
  runApp(
    const ProviderScope(
      child: QueryCacheAppScope(
        child: MyApp(), 
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: const Scaffold(body: Center(child: Text('Run your examples here.'))));
  }
}
