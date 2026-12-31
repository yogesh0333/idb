# Engineering evidence

- [Sync implementation](../lib/sync.dart) contains the local endpoint and sync queue.
- [Sync tests](../test/sync_test.dart) cover concurrent triggers, new saves and lost acknowledgements.
- [Visit form tests](../test/visit_form_test.dart) cover form behavior.
- [Recorded demo](fieldlog.mp4) shows offline save and automatic sync.

The queue keeps pending visits locally and can replay a lost acknowledgement. Run the existing Flutter checks described in the README.
