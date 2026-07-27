# Deployment checklist

- [ ] Confirm `solc` 0.8.20 or newer is installed.
- [ ] Run `bash tools/compile.sh` and check the ABI output.
- [ ] Choose an initial admin that is not a zero address.
- [ ] Confirm the admin key is available for the first grant cycle.
- [ ] Decide role numbers before the first production grant.
- [ ] Publish role meanings for consumers and indexers.
- [ ] Test `grant`, `revoke`, and repeated no-op calls on a test network.
- [ ] Test the two-step admin transfer flow.
- [ ] Verify event names match the indexer configuration.
- [ ] Keep `MAX_BATCH` in mind for scripted grants.
