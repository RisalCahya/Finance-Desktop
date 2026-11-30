import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_layout_tokens.dart';
import '../models/statistics_model.dart';
import '../services/statistics_service.dart';

enum _StatisticsPeriod { monthly, yearly }

class FinanceStatisticsSection extends StatefulWidget {
  final int refreshToken;

  const FinanceStatisticsSection({super.key, this.refreshToken = 0});

  @override
  State<FinanceStatisticsSection> createState() =>
      _FinanceStatisticsSectionState();
}

class _FinanceStatisticsSectionState extends State<FinanceStatisticsSection> {
  static const _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const _categoryColors = [
    Color(0xFF7C9CFF),
    Color(0xFF58C9A5),
    Color(0xFFE78B8B),
    Color(0xFFF2B866),
    Color(0xFFB38CFF),
    Color(0xFF6EC5D8),
    Color(0xFFD97FA6),
    Color(0xFF8EBB78),
  ];

  late int _selectedMonth;
  late int _selectedYear;
  _StatisticsPeriod _period = _StatisticsPeriod.monthly;
  bool _isLoading = true;
  Object? _error;
  FinanceStatistics? _statistics;
  List<MonthlyFinanceSummary> _monthlySummaries = const [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = now.month;
    _selectedYear = now.year;
    _loadStatistics();
  }

  @override
  void didUpdateWidget(covariant FinanceStatisticsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loadStatistics();
    }
  }

  Future<void> _loadStatistics() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final statisticsFuture = _period == _StatisticsPeriod.monthly
          ? StatisticsService.instance.getMonthlyStatistics(
              month: _selectedMonth,
              year: _selectedYear,
            )
          : StatisticsService.instance.getYearlyStatistics(year: _selectedYear);
      final summariesFuture = StatisticsService.instance.getMonthlySummaries(
        year: _selectedYear,
      );
      final results = await Future.wait<Object>([
        statisticsFuture,
        summariesFuture,
      ]);

      if (!mounted) {
        return;
      }
      setState(() {
        _statistics = results[0] as FinanceStatistics;
        _monthlySummaries = results[1] as List<MonthlyFinanceSummary>;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  void _changeMonth(int offset) {
    final month = DateTime(_selectedYear, _selectedMonth + offset);
    setState(() {
      _selectedMonth = month.month;
      _selectedYear = month.year;
    });
    _loadStatistics();
  }

  void _changeYear(int year) {
    setState(() => _selectedYear = year);
    _loadStatistics();
  }

  void _changePeriod(_StatisticsPeriod period) {
    if (_period == period) {
      return;
    }
    setState(() => _period = period);
    _loadStatistics();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Keuangan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          'Analisis pemasukan dan pengeluaran tanpa menghitung transfer.',
          style: TextStyle(color: AppColors.of(context).secondaryText),
        ),
        const SizedBox(height: 14),
        _buildFilters(),
        const SizedBox(height: 16),
        if (_isLoading)
          _StatisticsMessage(
            icon: CircularProgressIndicator(),
            title: 'Memuat statistik...',
          )
        else if (_error != null)
          _StatisticsMessage(
            icon: const Icon(Icons.error_outline, color: Color(0xFFE78B8B)),
            title: 'Statistik gagal dimuat',
            description: _error.toString(),
            action: TextButton.icon(
              onPressed: _loadStatistics,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          )
        else if (_statistics == null)
          _StatisticsMessage(
            icon: Icon(
              Icons.insights_outlined,
              color: AppColors.of(context).secondaryText,
            ),
            title: 'Statistik belum tersedia',
          )
        else ...[
          _buildSummaryCards(_statistics!.summary),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 840;
              final panelWidth = isWide
                  ? (constraints.maxWidth - 18) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  SizedBox(
                    width: panelWidth,
                    child: _MonthlyBarChart(data: _monthlySummaries),
                  ),
                  SizedBox(
                    width: panelWidth,
                    child: _CategoryDiagram(
                      categories: _statistics!.expenseByCategory,
                      colors: _categoryColors,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildFilters() {
    final years = List.generate(9, (index) => DateTime.now().year - 6 + index);
    if (!years.contains(_selectedYear)) {
      years.add(_selectedYear);
      years.sort();
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedButton<_StatisticsPeriod>(
          segments: const [
            ButtonSegment(
              value: _StatisticsPeriod.monthly,
              label: Text('Bulanan'),
              icon: Icon(Icons.calendar_view_month_outlined, size: 18),
            ),
            ButtonSegment(
              value: _StatisticsPeriod.yearly,
              label: Text('Tahunan'),
              icon: Icon(Icons.calendar_today_outlined, size: 18),
            ),
          ],
          selected: {_period},
          onSelectionChanged: (selection) => _changePeriod(selection.first),
        ),
        _FilterGroup(
          children: [
            if (_period == _StatisticsPeriod.monthly) ...[
              IconButton(
                tooltip: 'Bulan sebelumnya',
                onPressed: _isLoading ? null : () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              SizedBox(
                width: 100,
                child: Text(
                  _monthNames[_selectedMonth - 1],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                onPressed: _isLoading ? null : () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
              Container(
                width: 1,
                height: 24,
                color: AppColors.of(context).divider,
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 14),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _selectedYear,
                  onChanged: _isLoading
                      ? null
                      : (year) {
                          if (year != null) {
                            _changeYear(year);
                          }
                        },
                  items: years
                      .map(
                        (year) => DropdownMenuItem(
                          value: year,
                          child: Text(year.toString()),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
        ),
        IconButton(
          tooltip: 'Muat ulang statistik',
          onPressed: _isLoading ? null : _loadStatistics,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildSummaryCards(FinanceSummary summary) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 500
            ? 2
            : 1;
        final width = (constraints.maxWidth - (12 * (columns - 1))) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _StatisticsValueCard(
              width: width,
              title: 'Pemasukan',
              amount: summary.income,
              icon: Icons.south_west_rounded,
              color: const Color(0xFF58C9A5),
            ),
            _StatisticsValueCard(
              width: width,
              title: 'Pengeluaran',
              amount: summary.expense,
              icon: Icons.north_east_rounded,
              color: const Color(0xFFE78B8B),
            ),
            _StatisticsValueCard(
              width: width,
              title: 'Selisih',
              amount: summary.balance,
              icon: Icons.balance_outlined,
              color: summary.balance >= 0
                  ? AppColors.of(context).primary
                  : const Color(0xFFF2B866),
            ),
          ],
        );
      },
    );
  }
}

class _FilterGroup extends StatelessWidget {
  final List<Widget> children;

  const _FilterGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: AppRadii.controlRadius,
        border: Border.all(color: AppColors.of(context).border),
        boxShadow: AppShadows.card,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _StatisticsValueCard extends StatelessWidget {
  final double width;
  final String title;
  final int amount;
  final IconData icon;
  final Color color;

  const _StatisticsValueCard({
    required this.width,
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(context),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.of(context).secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatRupiah(amount),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyBarChart extends StatelessWidget {
  final List<MonthlyFinanceSummary> data;

  const _MonthlyBarChart({required this.data});

  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  Widget build(BuildContext context) {
    final maxAmount = data.fold<int>(
      0,
      (current, item) => math.max(current, math.max(item.income, item.expense)),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pemasukan vs Pengeluaran ${data.firstOrNull?.year ?? ''}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const _ChartLegend(),
          const SizedBox(height: 18),
          if (maxAmount == 0)
            SizedBox(
              height: 190,
              child: Center(
                child: Text(
                  'Belum ada transaksi pada tahun ini.',
                  style: TextStyle(color: AppColors.of(context).secondaryText),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final chartWidth = math.max(constraints.maxWidth, 600.0);
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: chartWidth,
                    height: 210,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: data.map((item) {
                        return Expanded(
                          child: Tooltip(
                            message:
                                '${_shortMonths[item.month - 1]}\n'
                                'Pemasukan: ${_formatRupiah(item.income)}\n'
                                'Pengeluaran: ${_formatRupiah(item.expense)}',
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        _Bar(
                                          value: item.income,
                                          maxValue: maxAmount,
                                          color: const Color(0xFF58C9A5),
                                        ),
                                        const SizedBox(width: 3),
                                        _Bar(
                                          value: item.expense,
                                          maxValue: maxAmount,
                                          color: const Color(0xFFE78B8B),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _shortMonths[item.month - 1],
                                  style: TextStyle(
                                    color: AppColors.of(context).secondaryText,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final int value;
  final int maxValue;
  final Color color;

  const _Bar({
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final height = maxValue == 0 ? 2.0 : 164 * value / maxValue;
    return Container(
      width: 10,
      height: math.max(2.0, height),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        _LegendItem(label: 'Pemasukan', color: Color(0xFF58C9A5)),
        _LegendItem(label: 'Pengeluaran', color: Color(0xFFE78B8B)),
      ],
    );
  }
}

class _CategoryDiagram extends StatelessWidget {
  final List<CategoryExpense> categories;
  final List<Color> colors;

  const _CategoryDiagram({required this.categories, required this.colors});

  @override
  Widget build(BuildContext context) {
    final total = categories.fold<int>(
      0,
      (current, category) => current + category.total,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pengeluaran per Kategori',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          if (categories.isEmpty || total == 0)
            SizedBox(
              height: 212,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.pie_chart_outline,
                      size: 38,
                      color: AppColors.of(context).secondaryText,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada pengeluaran pada periode ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.of(context).secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 420;
                final diagram = SizedBox(
                  width: 142,
                  height: 142,
                  child: CustomPaint(
                    painter: _DonutChartPainter(
                      categories: categories,
                      colors: colors,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'TOTAL',
                            style: TextStyle(
                              color: AppColors.of(context).secondaryText,
                              fontSize: 10,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Text(
                                _formatRupiahCompact(total),
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
                final legend = Column(
                  children: [
                    for (var index = 0; index < categories.length; index++)
                      _CategoryLegendItem(
                        category: categories[index],
                        color: colors[index % colors.length],
                      ),
                  ],
                );

                if (!isWide) {
                  return Column(
                    children: [diagram, const SizedBox(height: 16), legend],
                  );
                }
                return Row(
                  children: [
                    diagram,
                    const SizedBox(width: 20),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _CategoryLegendItem extends StatelessWidget {
  final CategoryExpense category;
  final Color color;

  const _CategoryLegendItem({required this.category, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              category.category,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatRupiah(category.total),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${category.percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: AppColors.of(context).secondaryText,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<CategoryExpense> categories;
  final List<Color> colors;

  const _DonutChartPainter({required this.categories, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final total = categories.fold<int>(
      0,
      (current, category) => current + category.total,
    );
    if (total == 0) {
      return;
    }

    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(
      center: center,
      radius: math.min(size.width, size.height) / 2 - 3,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    var startAngle = -math.pi / 2;

    for (var index = 0; index < categories.length; index++) {
      final sweep = categories[index].total / total * math.pi * 2;
      final gap = math.min(0.025, sweep / 4);
      paint.color = colors[index % colors.length];
      canvas.drawArc(
        rect,
        startAngle + gap / 2,
        math.max(0, sweep - gap),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.categories != categories;
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendItem({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: AppColors.of(context).secondaryText,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _StatisticsMessage extends StatelessWidget {
  final Widget icon;
  final String title;
  final String? description;
  final Widget? action;

  const _StatisticsMessage({
    required this.icon,
    required this.title,
    this.description,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: _panelDecoration(context),
      child: Column(
        children: [
          SizedBox(width: 28, height: 28, child: icon),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (description != null) ...[
            const SizedBox(height: 7),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.of(context).secondaryText),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 10), action!],
        ],
      ),
    );
  }
}

BoxDecoration _panelDecoration(BuildContext context) {
  final colors = AppColors.of(context);
  return BoxDecoration(
    color: colors.surface,
    borderRadius: AppRadii.cardRadius,
    border: Border.all(color: colors.border),
    boxShadow: AppShadows.card,
  );
}

String _formatRupiah(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    buffer.write(digits[index]);
    final remaining = digits.length - index - 1;
    if (remaining > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
  }
  return '${isNegative ? '-' : ''}Rp ${buffer.toString()}';
}

String _formatRupiahCompact(int amount) {
  if (amount >= 1000000000) {
    return 'Rp ${(amount / 1000000000).toStringAsFixed(1)} M';
  }
  if (amount >= 1000000) {
    return 'Rp ${(amount / 1000000).toStringAsFixed(1)} jt';
  }
  if (amount >= 1000) {
    return 'Rp ${(amount / 1000).toStringAsFixed(1)} rb';
  }
  return _formatRupiah(amount);
}
