import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import 'design.dart';
import 'log_controller.dart';
import 'visit_form.dart';
import 'visits.dart';

class Home extends StatefulWidget {
  const Home({super.key, required this.log});
  final LogController log;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final scroll = ScrollController();
  LogController get log => widget.log;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VisitForm(store: log.store)),
    );
    if (!mounted || saved != true) return;
    if (scroll.hasClients) scroll.jumpTo(0);
    await log.refresh();
    log.sync();
  }

  void showSync() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ListenableBuilder(
        listenable: log,
        builder: (context, _) {
          final online = log.queue.online;
          final sending = log.queue.sendingId != null;
          final down = log.endpoint.unavailable;
          return SingleChildScrollView(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sync status',
                      style: type(24, weight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      log.pending == 0
                          ? 'All visits synced'
                          : '${log.pending} pending across all days',
                      style: type(17, weight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      !online
                          ? 'You’re offline. Visits stay on this phone and sync when you reconnect.'
                          : down
                          ? 'The test server is unavailable. Your visits are safe on this phone.'
                          : 'Visits save on this phone first. Failed uploads retry automatically while the app is open.',
                      style: type(15, color: muted),
                    ),
                    const SizedBox(height: 14),
                    const Divider(),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Simulate server failure', style: type(16)),
                      subtitle: Text(
                        'Local demo only',
                        style: type(13, color: muted),
                      ),
                      value: down,
                      onChanged: (value) => log.setUnavailable(value),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: online && !sending && log.pending > 0
                          ? () => log.sync(force: true)
                          : null,
                      icon: const Icon(Icons.sync_rounded),
                      label: Text(sending ? 'Syncing…' : 'Sync now'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: log,
    builder: (context, _) {
      final visits = log.visits;
      final online = log.queue.online;
      final trouble = !online || log.endpoint.unavailable;
      final status = !online
          ? 'Offline'
          : trouble
          ? 'Server down'
          : 'Online';
      return Scaffold(
        bottomNavigationBar: ActionBar('Log visit', Icons.add_rounded, add),
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            controller: scroll,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        SvgPicture.asset('assets/mark.svg', width: 38),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Fieldlog',
                            style: type(24, weight: FontWeight.w800),
                          ),
                        ),
                        TextButton(
                          onPressed: showSync,
                          style: TextButton.styleFrom(
                            backgroundColor: trouble ? honey : mint,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            minimumSize: const Size(0, 36),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 9,
                                color: trouble
                                    ? amber
                                    : const Color(0xff228158),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                status,
                                style: type(
                                  13,
                                  color: trouble ? amber : forest,
                                  weight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.expand_more_rounded,
                                size: 18,
                                color: trouble ? amber : forest,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (visits != null) _Summary(visits, log.day),
                    if (log.readFailed)
                      TextButton(
                        onPressed: log.refresh,
                        child: const Text(
                          'Couldn’t read visits. Tap to retry.',
                        ),
                      ),
                    if (visits != null && visits.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 24, bottom: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Visit log',
                                style: type(20, weight: FontWeight.bold),
                              ),
                            ),
                            Text('Newest first', style: type(13, color: muted)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (visits == null && !log.readFailed)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (visits != null && visits.isEmpty && !log.readFailed)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 28,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset('assets/shop.svg', width: 208),
                        const SizedBox(height: 18),
                        Text(
                          'No visits yet',
                          style: type(23, weight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Log your first shop visit to get started.',
                          textAlign: TextAlign.center,
                          style: type(15, color: muted),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              if (visits != null)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: visits.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _VisitCard(visits[i], log, showSync),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _Summary extends StatelessWidget {
  const _Summary(this.visits, this.day);
  final List<Visit> visits;
  final DateTime day;

  Widget metric(int count, String label, Color color) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: type(29, weight: FontWeight.bold, color: color),
        ),
        Text(label, style: type(13, color: Colors.white)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final synced = visits.where((v) => v.synced).length;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: forest,
        borderRadius: BorderRadius.circular(23),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                colors: [Colors.transparent, Colors.white, Colors.white],
                stops: [0, .48, 1],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: SvgPicture.asset(
                'assets/route.svg',
                width: 153,
                fit: BoxFit.cover,
                alignment: Alignment.topRight,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today’s visits',
                  style: type(25, weight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('EEEE, d MMMM').format(day),
                  style: type(14, color: const Color(0xffc3dcd1)),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    metric(visits.length, 'Total', Colors.white),
                    metric(synced, 'Synced', lime),
                    metric(
                      visits.length - synced,
                      'Pending',
                      const Color(0xffffd28e),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard(this.visit, this.log, this.showSync);
  final Visit visit;
  final LogController log;
  final VoidCallback showSync;

  @override
  Widget build(BuildContext context) {
    final outcome = visit.outcome;
    final photo = visit.photo;
    final sending = log.queue.sendingId == visit.id;
    final retry = log.queue.online && visit.failures > 0;
    final status = visit.synced
        ? 'Synced'
        : sending
        ? 'Syncing'
        : retry
        ? 'Retrying'
        : 'Pending';
    final color = visit.synced ? Outcome.order.color : amber;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (photo == null)
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: outcome.tint,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(outcome.icon, color: outcome.color, size: 23),
                )
              else
                InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => Dialog(
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Image.memory(photo, semanticLabel: visit.shop),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: IconButton.filled(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      photo,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                      semanticLabel: 'View shop photo',
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(visit.shop, style: type(17, weight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(
                      outcome.label,
                      style: type(
                        14,
                        color: outcome.color,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (visit.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                visit.note,
                style: type(15, color: muted, weight: FontWeight.w400),
              ),
            ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: line),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 16, color: muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  DateFormat('h:mm a').format(visit.time),
                  style: type(13, color: muted),
                ),
              ),
              InkWell(
                onTap: showSync,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        visit.synced
                            ? Icons.cloud_done_outlined
                            : sending || retry
                            ? Icons.sync_rounded
                            : Icons.cloud_upload_outlined,
                        size: 18,
                        color: color,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        status,
                        style: type(13, color: color, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
