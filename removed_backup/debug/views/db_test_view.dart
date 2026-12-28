import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';

class DbTestView extends StatefulWidget {
  const DbTestView({super.key});

  @override
  State<DbTestView> createState() => _DbTestViewState();
}

class _DbTestViewState extends State<DbTestView> {
  bool _loading = true;
  final List<_DiagnosticResult> _results = [];

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _loading = true;
      _results.clear();
    });

    final results = <_DiagnosticResult>[];
    try {
      final raw = await rootBundle.loadString('assets/supabase_config.json');
      final config = jsonDecode(raw) as Map<String, dynamic>;
      final url = config['url'] as String? ?? '';
      final key = config['anonKey'] as String? ?? '';
      results.add(
        _DiagnosticResult(
          url.startsWith('https://') && key.isNotEmpty,
          'Settings file',
          url.startsWith('https://') && key.isNotEmpty
              ? 'Project URL and publishable key found.'
              : 'Supabase settings are missing.',
        ),
      );

      final client = Supabase.instance.client;
      try {
        final restaurants = await client
            .from('restaurants')
            .select('name')
            .order('sort_order');
        final names = restaurants
            .map((row) => row['name']?.toString() ?? '')
            .where((name) => name.isNotEmpty)
            .join(', ');
        results.add(
          _DiagnosticResult(
            restaurants.isNotEmpty,
            'Restaurants',
            restaurants.isEmpty
                ? 'Connected, but the restaurant table is empty.'
                : '${restaurants.length} found: $names',
          ),
        );
      } catch (error) {
        results.add(_DiagnosticResult(false, 'Restaurants', error.toString()));
      }

      try {
        final items = await client.from('menu_items').select('id').limit(1);
        results.add(
          _DiagnosticResult(
            items.isNotEmpty,
            'Menu items',
            items.isEmpty
                ? 'Connected, but no menu items were found.'
                : 'Menu items are accessible.',
          ),
        );
      } catch (error) {
        results.add(_DiagnosticResult(false, 'Menu items', error.toString()));
      }

      try {
        final orders = await client.from('orders').select('id').limit(1);
        results.add(
          _DiagnosticResult(
            orders.isEmpty,
            'Orders are private',
            orders.isEmpty
                ? 'No orders are readable anonymously. Good.'
                : 'Warning: orders may be readable anonymously.',
          ),
        );
      } catch (_) {
        results.add(
          const _DiagnosticResult(
            true,
            'Orders are private',
            'Anonymous order access is blocked. Good.',
          ),
        );
      }
    } catch (error) {
      results.add(_DiagnosticResult(false, 'Settings file', error.toString()));
    }

    if (!mounted) return;
    setState(() {
      _results
        ..clear()
        ..addAll(results);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Database connection test'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _run,
            tooltip: 'Run again',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final result = _results[index];
                final color = result.ok
                    ? AppColors.success
                    : AppColors.destructive;
                return AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        result.ok
                            ? Icons.check_circle_rounded
                            : Icons.error_outline_rounded,
                        color: color,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              result.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.foreground,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              result.detail,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _DiagnosticResult {
  const _DiagnosticResult(this.ok, this.title, this.detail);

  final bool ok;
  final String title;
  final String detail;
}
