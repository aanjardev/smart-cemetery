import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/navigation.dart';
import '../../core/navigation_cache.dart';
import '../../core/location.dart';
import 'navigation_map.dart';
import '../auth/session_screen.dart';

class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.future,
    required this.retry,
    required this.builder,
  });
  final Future<T> future;
  final VoidCallback retry;
  final Widget Function(T) builder;
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: CircularProgressIndicator(semanticsLabel: 'Memuat data'),
          ),
        );
      }
      if (snapshot.hasError) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(snapshot.error.toString(), textAlign: TextAlign.center),
              TextButton(onPressed: retry, child: const Text('Coba lagi')),
            ],
          ),
        );
      }
      return builder(snapshot.data as T);
    },
  );
}

class Pagination extends StatelessWidget {
  const Pagination({
    super.key,
    required this.page,
    required this.limit,
    required this.total,
    required this.onPage,
  });
  final int page, limit, total;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      IconButton(
        tooltip: 'Halaman sebelumnya',
        onPressed: page > 1 ? () => onPage(page - 1) : null,
        icon: const Icon(Icons.chevron_left),
      ),
      Text('Halaman $page • $total hasil'),
      IconButton(
        tooltip: 'Halaman berikutnya',
        onPressed: page * limit < total ? () => onPage(page + 1) : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}

void _open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api});
  final ApiClient api;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<PageResult<Cemetery>> _future;
  int _page = 1;
  @override
  void initState() {
    super.initState();
    _future = widget.api.cemeteries();
  }

  void _load([int? page]) => setState(() {
    _page = page ?? _page;
    _future = widget.api.cemeteries(page: _page);
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Smart Cemetery'),
      actions: [
        IconButton(
          tooltip: 'Akun',
          icon: const Icon(Icons.person_outline),
          onPressed: () => _open(context, const SessionScreen()),
        ),
        IconButton(
          tooltip: 'Navigasi tersimpan',
          icon: const Icon(Icons.offline_pin_outlined),
          onPressed: () =>
              _open(context, SavedNavigationScreen(api: widget.api)),
        ),
        IconButton(
          tooltip: 'Cari makam',
          icon: const Icon(Icons.search),
          onPressed: () => _open(context, SearchScreen(api: widget.api)),
        ),
      ],
    ),
    body: SafeArea(
      child: AsyncView(
        future: _future,
        retry: _load,
        builder: (result) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Daftar TPU',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Data simulasi. Koordinat sintetis, bukan lokasi kampus sebenarnya.',
              ),
            ),
            FilledButton.icon(
              onPressed: () => _open(context, SearchScreen(api: widget.api)),
              icon: const Icon(Icons.search),
              label: const Text('Cari makam'),
            ),
            if (result.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Belum ada TPU aktif.'),
              ),
            for (final cemetery in result.items)
              Card(
                child: ListTile(
                  title: Text(cemetery.name),
                  subtitle: Text(cemetery.address),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(
                    context,
                    CemeteryScreen(api: widget.api, cemeteryId: cemetery.id),
                  ),
                ),
              ),
            Pagination(
              page: result.page,
              limit: result.limit,
              total: result.total,
              onPage: _load,
            ),
          ],
        ),
      ),
    ),
  );
}

const _labels = {
  'AVAILABLE': 'Tersedia',
  'RESERVED': 'Direservasi',
  'OCCUPIED': 'Terisi',
  'RESTRICTED': 'Dibatasi',
  'INACTIVE': 'Tidak aktif',
};
const _colors = {
  'AVAILABLE': Colors.green,
  'RESERVED': Colors.orange,
  'OCCUPIED': Colors.red,
  'RESTRICTED': Colors.purple,
  'INACTIVE': Colors.grey,
};

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.count});
  final String status;
  final int? count;
  @override
  Widget build(BuildContext context) => Chip(
    backgroundColor: _colors[status]!.withValues(alpha: 0.15),
    label: Text('${_labels[status]}${count == null ? '' : ': $count'}'),
  );
}

class CemeteryScreen extends StatefulWidget {
  const CemeteryScreen({
    super.key,
    required this.api,
    required this.cemeteryId,
  });
  final ApiClient api;
  final String cemeteryId;
  @override
  State<CemeteryScreen> createState() => _CemeteryScreenState();
}

class _CemeteryScreenState extends State<CemeteryScreen> {
  late Future<(CemeteryDetail, List<Availability>)> _future;
  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<(CemeteryDetail, List<Availability>)> _fetch() async {
    final values = await Future.wait<dynamic>([
      widget.api.cemetery(widget.cemeteryId),
      widget.api.availability(widget.cemeteryId),
    ]);
    return (values[0] as CemeteryDetail, values[1] as List<Availability>);
  }

  void _load() => setState(() {
    _future = _fetch();
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail TPU')),
    body: SafeArea(
      child: AsyncView(
        future: _future,
        retry: _load,
        builder: (value) {
          final (detail, availability) = value;
          final byBlock = {for (final row in availability) row.blockId: row};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                detail.cemetery.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(detail.cemetery.address),
              CemeteryMapsButton(cemetery: detail.cemetery),
              OutlinedButton(
                onPressed: () => _open(
                  context,
                  NavigationScreen(
                    api: widget.api,
                    cemeteryId: widget.cemeteryId,
                  ),
                ),
                child: const Text('Rute internal demo'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _open(
                  context,
                  SearchScreen(api: widget.api, cemeteryId: widget.cemeteryId),
                ),
                child: const Text('Cari makam di TPU ini'),
              ),
              if (detail.blocks.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Belum ada blok aktif.'),
                ),
              for (final zone in detail.zones) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 8),
                  child: Text(
                    zone.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                for (final block in zone.blocks)
                  Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                block.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (byBlock[block.id] case final counts?)
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    for (final status in plotStatuses)
                                      StatusChip(
                                        status: status,
                                        count: counts.counts[status],
                                      ),
                                  ],
                                )
                              else
                                const Text('Ketersediaan belum tersedia.'),
                            ],
                          ),
                        ),
                        BlockPlots(
                          key: ValueKey(block.id),
                          api: widget.api,
                          block: block,
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class BlockPlots extends StatefulWidget {
  const BlockPlots({super.key, required this.api, required this.block});
  final ApiClient api;
  final Block block;
  @override
  State<BlockPlots> createState() => _BlockPlotsState();
}

class _BlockPlotsState extends State<BlockPlots> {
  Future<PageResult<Plot>>? _future;
  int _page = 1;
  void _load([int? page]) => setState(() {
    _page = page ?? _page;
    _future = widget.api.plots(widget.block.id, page: _page);
  });
  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text('Lihat petak ${widget.block.code}'),
    onExpansionChanged: (expanded) {
      if (expanded && _future == null) _load();
    },
    children: [
      if (_future != null)
        AsyncView(
          future: _future!,
          retry: _load,
          builder: (result) => Column(
            children: [
              if (result.items.isEmpty) const Text('Belum ada petak.'),
              for (final plot in result.items)
                ListTile(
                  title: Text(plot.plotNumber),
                  subtitle: Wrap(children: [StatusChip(status: plot.status)]),
                ),
              Pagination(
                page: result.page,
                limit: result.limit,
                total: result.total,
                onPage: _load,
              ),
            ],
          ),
        ),
    ],
  );
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.api, this.cemeteryId});
  final ApiClient api;
  final String? cemeteryId;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _name = TextEditingController();
  final _plot = TextEditingController();
  late Future<List<Cemetery>> _cemeteries;
  late Future<PageResult<Grave>> _results;
  String? _cemeteryId, _blockId, _blockError;
  List<Block> _blocks = [];
  bool _loadingBlocks = false;
  int _blockRequest = 0;
  int _page = 1;
  String _submittedName = '', _submittedPlot = '';
  String? _submittedCemetery, _submittedBlock;
  @override
  void initState() {
    super.initState();
    _cemeteryId = widget.cemeteryId;
    _submittedCemetery = widget.cemeteryId;
    _cemeteries = widget.api.allCemeteries();
    _results = widget.api.search(cemeteryId: _cemeteryId);
    if (_cemeteryId != null) _loadBlocks(_cemeteryId);
  }

  @override
  void dispose() {
    _name.dispose();
    _plot.dispose();
    super.dispose();
  }

  Future<void> _loadBlocks(String? id) async {
    final request = ++_blockRequest;
    setState(() {
      _blocks = [];
      _blockId = null;
      _blockError = null;
      _loadingBlocks = id != null;
    });
    if (id == null) return;
    try {
      final detail = await widget.api.cemetery(id);
      if (!mounted || request != _blockRequest) return;
      setState(() {
        _blocks = detail.blocks;
        _loadingBlocks = false;
      });
    } catch (_) {
      if (!mounted || request != _blockRequest) return;
      setState(() {
        _loadingBlocks = false;
        _blockError = 'Gagal memuat blok.';
      });
    }
  }

  void _search() {
    _submittedName = _name.text;
    _submittedPlot = _plot.text;
    _submittedCemetery = _cemeteryId;
    _submittedBlock = _blockId;
    _loadResults(1);
  }

  void _loadResults([int? page]) => setState(() {
    _page = page ?? _page;
    _results = widget.api.search(
      q: _submittedName,
      plotNumber: _submittedPlot,
      cemeteryId: _submittedCemetery,
      blockId: _submittedBlock,
      page: _page,
    );
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cari makam')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            maxLength: 100,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(labelText: 'Nama almarhum'),
            onSubmitted: (_) {
              if (!_loadingBlocks) _search();
            },
          ),
          AsyncView(
            future: _cemeteries,
            retry: () => setState(() {
              _cemeteries = widget.api.allCemeteries();
            }),
            builder: (cemeteries) => DropdownButtonFormField<String>(
              key: ValueKey(_cemeteryId),
              initialValue: cemeteries.any((c) => c.id == _cemeteryId)
                  ? _cemeteryId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'TPU'),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('Semua TPU'),
                ),
                for (final cemetery in cemeteries)
                  DropdownMenuItem(
                    value: cemetery.id,
                    child: Text(cemetery.name),
                  ),
              ],
              onChanged: (id) {
                setState(() => _cemeteryId = id);
                _loadBlocks(id);
              },
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('$_cemeteryId:$_blockId'),
            initialValue: _blockId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _loadingBlocks ? 'Memuat blok…' : 'Blok',
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('Semua blok'),
              ),
              for (final block in _blocks)
                DropdownMenuItem(value: block.id, child: Text(block.name)),
            ],
            onChanged:
                _cemeteryId == null || _loadingBlocks || _blockError != null
                ? null
                : (id) => setState(() => _blockId = id),
          ),
          if (_blockError != null)
            Row(
              children: [
                Expanded(child: Text(_blockError!)),
                TextButton(
                  onPressed: () => _loadBlocks(_cemeteryId),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _plot,
            maxLength: 50,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(labelText: 'Nomor petak'),
            onSubmitted: (_) {
              if (!_loadingBlocks) _search();
            },
          ),
          FilledButton(
            onPressed: _loadingBlocks ? null : _search,
            child: const Text('Cari'),
          ),
          const SizedBox(height: 24),
          AsyncView(
            future: _results,
            retry: _loadResults,
            builder: (result) => Column(
              children: [
                if (result.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Tidak ada makam ditemukan.'),
                  ),
                for (final grave in result.items)
                  Card(
                    child: ListTile(
                      title: Text(grave.deceasedName),
                      subtitle: Text(
                        '${grave.cemeteryName} • ${grave.blockName} • ${grave.plotNumber}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(
                        context,
                        GraveScreen(api: widget.api, graveId: grave.id),
                      ),
                    ),
                  ),
                Pagination(
                  page: result.page,
                  limit: result.limit,
                  total: result.total,
                  onPage: _loadResults,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class GraveScreen extends StatefulWidget {
  const GraveScreen({super.key, required this.api, required this.graveId});
  final ApiClient api;
  final String graveId;
  @override
  State<GraveScreen> createState() => _GraveScreenState();
}

class _GraveScreenState extends State<GraveScreen> {
  late Future<Grave> _future;
  @override
  void initState() {
    super.initState();
    _future = widget.api.grave(widget.graveId);
  }

  void _load() => setState(() {
    _future = widget.api.grave(widget.graveId);
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail makam')),
    body: SafeArea(
      child: AsyncView(
        future: _future,
        retry: _load,
        builder: (grave) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              grave.deceasedName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            Text('Tanggal pemakaman: ${grave.formattedDate}'),
            Text('TPU: ${grave.cemeteryName}'),
            Text('Zona: ${grave.zoneName}'),
            Text('Blok: ${grave.blockName}'),
            Text('Petak: ${grave.plotNumber}'),
            const SizedBox(height: 24),
            const Text('Lokasi perkiraan • koordinat demo sintetis'),
            SelectableText(
              '${grave.latitude.toStringAsFixed(6)}, ${grave.longitude.toStringAsFixed(6)}',
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => _open(
                context,
                NavigationScreen(
                  api: widget.api,
                  cemeteryId: grave.cemeteryId,
                  blockId: grave.blockId,
                  plotId: grave.plotId,
                ),
              ),
              child: const Text('Rute ke akses blok'),
            ),
            OutlinedButton(
              onPressed: () => _open(
                context,
                CemeteryScreen(api: widget.api, cemeteryId: grave.cemeteryId),
              ),
              child: const Text('Lihat TPU'),
            ),
          ],
        ),
      ),
    ),
  );
}

class CemeteryMapsButton extends StatefulWidget {
  const CemeteryMapsButton({super.key, required this.cemetery});
  final Cemetery cemetery;
  @override
  State<CemeteryMapsButton> createState() => _CemeteryMapsButtonState();
}

class _CemeteryMapsButtonState extends State<CemeteryMapsButton> {
  bool _opening = false;
  Future<void> _openMaps() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lokasi demo sintetis'),
        content: const Text(
          'Koordinat ini bukan lokasi kampus sebenarnya. Buka hanya untuk simulasi, bukan perjalanan lapangan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buka simulasi'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _opening = true);
    try {
      await openCemeteryMaps(
        widget.cemetery.latitude,
        widget.cemetery.longitude,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat membuka peta. Pasang Google Maps atau browser, lalu coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _opening ? null : _openMaps,
    icon: const Icon(Icons.map_outlined),
    label: Text(_opening ? 'Membuka peta…' : 'Buka di Google Maps (demo)'),
  );
}

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({
    super.key,
    required this.api,
    required this.cemeteryId,
    this.blockId,
    this.plotId,
  });
  final ApiClient api;
  final String cemeteryId;
  final String? blockId;
  final String? plotId;
  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class SavedNavigationScreen extends StatefulWidget {
  const SavedNavigationScreen({super.key, required this.api});
  final ApiClient api;
  @override
  State<SavedNavigationScreen> createState() => _SavedNavigationScreenState();
}

class _SavedNavigationScreenState extends State<SavedNavigationScreen> {
  late Future<List<NavigationSnapshot>> _future;
  @override
  void initState() {
    super.initState();
    _future = savedNavigation(widget.api);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Navigasi tersimpan')),
    body: AsyncView(
      future: _future,
      retry: () => setState(() {
        _future = savedNavigation(widget.api);
      }),
      builder: (items) => ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Cache jalur demo, bukan status petak terbaru. Buka rute saat online untuk menyimpan pembaruan.',
            ),
          ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada navigasi tersimpan. Buka rute TPU saat online terlebih dahulu.',
              ),
            ),
          for (final item in items)
            ListTile(
              title: Text(item.detail.cemetery.name),
              subtitle: const Text('Buka jalur tersimpan'),
              onTap: () => _open(
                context,
                NavigationScreen(
                  api: widget.api,
                  cemeteryId: item.graph.cemeteryId,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _NavigationScreenState extends State<NavigationScreen>
    with WidgetsBindingObserver {
  late Future<NavigationSnapshot> _future;
  String? _start, _block, _plot;
  DeviceLocation? _location;
  String? _locationMessage;
  bool _locating = false;
  int _locationRequest = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _block = widget.blockId;
    _plot = widget.plotId;
    _future = _fetch();
  }

  Future<NavigationSnapshot> _fetch() =>
      loadNavigation(widget.api, widget.cemeteryId);

  @override
  void dispose() {
    _locationRequest++;
    WidgetsBinding.instance.removeObserver(this);
    cancelLocation();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _locationRequest++;
      cancelLocation();
      if (mounted && _locating) {
        setState(() {
          _locating = false;
          _locationMessage =
              'Pembacaan lokasi dihentikan saat aplikasi di background.';
        });
      }
    }
  }

  Future<void> _useLocation(NavigationGraph graph) async {
    final request = ++_locationRequest;
    setState(() {
      _locating = true;
      _locationMessage = null;
    });
    try {
      final location = await readLocation();
      if (!mounted || request != _locationRequest) return;
      final node = location.eligibleStart(graph);
      setState(() {
        _location = location;
        if (node != null) {
          _start = node.id;
          _locationMessage = 'Titik awal terdekat: ${node.label}.';
        } else {
          _locationMessage =
              'Lokasi terlalu jauh, lama, atau akurasi >50 m. Pilih titik awal manual; node demo tidak dipilih otomatis.';
        }
      });
    } catch (error) {
      if (mounted && request == _locationRequest) {
        setState(() => _locationMessage = locationError(error));
      }
    } finally {
      if (mounted && request == _locationRequest) {
        setState(() => _locating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Rute internal demo')),
    body: SafeArea(
      child: AsyncView(
        future: _future,
        retry: () => setState(() {
          _future = _fetch();
        }),
        builder: (result) {
          final graph = result.graph;
          final detail = result.detail;
          if (graph.nodes.isEmpty) {
            return const Center(child: Text('Jalur belum tersedia.'));
          }
          final entrances = graph.nodes.where((n) => n.kind == 'ENTRANCE');
          final start = graph.nodes.any((n) => n.id == _start)
              ? _start!
              : (entrances.isEmpty ? graph.nodes.first.id : entrances.first.id);
          final blocks = detail.blocks
              .where((b) => graph.blockAccess.containsKey(b.id))
              .toList();
          final block = blocks.any((b) => b.id == _block)
              ? _block
              : (blocks.isEmpty ? null : blocks.first.id);
          final target = graph.blockAccess[block];
          final route = target == null
              ? null
              : graph.shortestPath(start, target);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                detail.cemetery.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(
                '${result.offline ? 'OFFLINE • cache lokal' : 'Data server'} • diperbarui ${result.savedAt.toLocal().toIso8601String().substring(0, 16).replaceFirst('T', ' ')}',
              ),
              if (result.offline)
                const Text(
                  'Jalur dan status petak tersimpan mungkin sudah berubah. Status snapshot bukan status terbaru.',
                ),
              if (!result.persisted)
                const Text(
                  'Cache gagal disimpan. Rute ini hanya tersedia selama layar terbuka.',
                ),
              TextButton(
                onPressed: () => setState(() {
                  _future = _fetch();
                }),
                child: const Text('Perbarui jalur'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'SIMULASI: jalur dan koordinat sintetis, belum disurvei. Rute berakhir di akses blok; jalur menuju petak belum tersedia. GPS belum digunakan sampai tombol lokasi ditekan.',
                ),
              ),
              OutlinedButton.icon(
                onPressed: _locating ? null : () => _useLocation(graph),
                icon: const Icon(Icons.my_location),
                label: Text(
                  _locating
                      ? 'Mencari lokasi (maksimal 15 detik)…'
                      : 'Gunakan lokasi saya',
                ),
              ),
              if (_locationMessage != null)
                Text(_locationMessage!, semanticsLabel: _locationMessage),
              if (_location != null)
                Text(
                  'Jarak ke TPU (garis lurus): ${haversine(_location!.latitude, _location!.longitude, detail.cemetery.latitude, detail.cemetery.longitude).toStringAsFixed(1)} m. Akurasi ±${_location!.accuracy.toStringAsFixed(0)} m.',
                ),
              DropdownButtonFormField<String>(
                key: ValueKey('start:$start'),
                initialValue: start,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Titik awal'),
                items: [
                  for (final node in graph.nodes)
                    DropdownMenuItem(value: node.id, child: Text(node.label)),
                ],
                onChanged: (value) => setState(() => _start = value),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: ValueKey('target:$block'),
                initialValue: block,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Blok tujuan'),
                items: [
                  for (final b in blocks)
                    DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
                onChanged: blocks.isEmpty
                    ? null
                    : (value) => setState(() {
                        _block = value;
                        _plot = null;
                      }),
              ),
              const SizedBox(height: 24),
              NavigationMap(
                graph: graph,
                route: route,
                plots: result.plots.values.expand((p) => p).toList(),
                selectedPlotId: _plot,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final status in plotStatuses) StatusChip(status: status),
                ],
              ),
              const Text(
                'Cincin: petak tujuan. Pilih nomor petak pada daftar per blok untuk informasi. Status mengikuti waktu snapshot.',
              ),
              if (result.formatVersion == 1)
                const Text(
                  'Cache lama belum memuat petak. Perbarui jalur saat online.',
                ),
              for (final b in detail.blocks)
                ExpansionTile(
                  title: Text('Petak ${b.name}'),
                  initiallyExpanded: b.id == block,
                  children: [
                    for (final plot in result.plots[b.id] ?? <Plot>[])
                      ListTile(
                        selected: plot.id == _plot,
                        title: Text(plot.plotNumber),
                        subtitle: Text(
                          '${_labels[plot.status]} • versi ${plot.version}',
                        ),
                        onTap: () {
                          setState(() {
                            _plot = plot.id;
                            _block = b.id;
                          });
                          showDialog<void>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text('Petak ${plot.plotNumber}'),
                              content: Text(
                                '${b.name}\n${_labels[plot.status]} • versi ${plot.version}\nLokasi perkiraan: ${plot.latitude}, ${plot.longitude}\nStatus snapshot ${result.savedAt.toLocal()}; bukan jaminan ketersediaan terbaru.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Tutup'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              const SizedBox(height: 24),
              if (route == null)
                const Text('Tidak ada jalur menuju blok ini.')
              else ...[
                Text(
                  'Jarak jalur: ${route.meters.toStringAsFixed(1)} m',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Jarak garis lurus: ${haversine(route.nodes.first.latitude, route.nodes.first.longitude, route.nodes.last.latitude, route.nodes.last.longitude).toStringAsFixed(1)} m',
                ),
                for (final (index, node) in route.nodes.indexed)
                  ListTile(
                    leading: Text('${index + 1}'),
                    title: Text(node.label),
                    subtitle: Text(
                      '${node.latitude.toStringAsFixed(6)}, ${node.longitude.toStringAsFixed(6)}',
                    ),
                  ),
              ],
              CemeteryMapsButton(cemetery: detail.cemetery),
            ],
          );
        },
      ),
    ),
  );
}
