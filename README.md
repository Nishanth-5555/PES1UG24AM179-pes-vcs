# PES-VCS Lab Report

Name: nishant n aralaguppe

SRN: PES1UG24AM179

Repository: `PES1UG24AM179-pes-vcs`

Original lab handout: [LAB_INSTRUCTIONS.md](LAB_INSTRUCTIONS.md)

## Implementation Summary

Implemented the required TODOs in:

- `object.c`
- `tree.c`
- `index.c`
- `commit.c`

Validated with:

- `./test_objects`
- `./test_tree`
- `make test-integration`

All required screenshot artifacts are saved under [screenshots](screenshots).

## Screenshot Index

Phase 1:

- 1A: [test_objects output](screenshots/1A_test_objects.png)
- 1B: [sharded object store listing](screenshots/1B_objects_find.png)

Phase 2:

- 2A: [test_tree output](screenshots/2A_test_tree.png)
- 2B: [raw tree object xxd output](screenshots/2B_tree_xxd.png)

Phase 3:

- 3A: [init add status sequence](screenshots/3A_status_sequence.png)
- 3B: [index file contents](screenshots/3B_index_contents.png)

Phase 4:

- 4A: [commit log with three commits](screenshots/4A_commit_log.png)
- 4B: [repository file growth inside .pes](screenshots/4B_pes_files.png)
- 4C: [HEAD and branch refs](screenshots/4C_refs.png)

Final:

- [integration test output](screenshots/final_integration.png)

## Analysis Answers

### Q5.1

`pes checkout <branch>` would need to update `.pes/HEAD` or the branch ref it points to, read the target branch’s commit, load its root tree, and then rewrite the working directory so tracked files match that tree exactly. It would also need to update the index so the staged metadata matches the checked-out snapshot.

The complex part is the working directory transition. Checkout is not just a pointer change. It has to create new files, update modified files, remove tracked files that no longer exist in the target branch, recreate directory structure, preserve file modes, and detect conflicts with local uncommitted work before changing anything.

### Q5.2

To detect a dirty-working-directory conflict using only the index and object store:

1. Read the current index entry for each tracked path.
2. Compare the working file’s metadata against the index metadata. If `mtime` or `size` differs, the file is locally modified.
3. Read the target branch’s commit, walk its tree, and find the object hash for the same path.
4. If the working file is locally modified and the target branch has a different blob hash for that path than the current index or HEAD state, checkout must refuse.

This works because the index is the cached snapshot of the current checked-out state, and the object store gives the exact blob identity for the target branch version.

### Q5.3

In detached HEAD state, `HEAD` contains a commit hash directly instead of `ref: refs/heads/<name>`. New commits still get created normally, but no branch name moves forward with them. The commits exist, but they are easy to lose because no branch reference keeps them reachable.

The user can recover them by creating a branch or tag that points to the detached commit chain before garbage collection removes it. In Git, reflog can also help find those commits; in PES-VCS, the equivalent recovery would be to manually record the commit hash and create a branch ref pointing to it.

### Q6.1

A garbage collector would do a mark-and-sweep pass:

1. Start from every reachable root reference: all files in `.pes/refs/heads/` and possibly `HEAD` if detached.
2. For each referenced commit, mark the commit hash reachable.
3. Parse that commit, mark its tree, then recursively walk every subtree and blob reachable from that tree.
4. Store reachable hashes in a hash set for `O(1)` membership checks.
5. After marking finishes, scan `.pes/objects/` and delete any object whose hash is not in the reachable set.

For 100,000 commits and 50 branches, the traversal starts from only 50 roots, but in the worst case it still walks nearly all unique commits, trees, and blobs reachable from them. If the branches mostly share history, the reachable commit count is still around 100,000, plus all referenced tree and blob objects. So the visit count is on the order of the total live object count, not `100000 * 50`.

### Q6.2

Concurrent GC is dangerous because commit creation is multi-step. A race looks like this:

1. A commit operation writes a new tree or blob object.
2. Before the branch ref is updated, those objects are not yet reachable from any branch.
3. A concurrent GC scans refs, does not see the new objects as reachable, and deletes them.
4. The commit operation then writes the commit object and updates the branch ref to point at a commit whose tree or blobs were just deleted.

That leaves the repository with broken references.

Git avoids this by coordinating object creation and GC carefully. Real Git uses mechanisms such as temporary reachability protection, reflogs, packfile strategies, grace periods, and lock or transaction patterns so brand-new objects are not collected before refs are updated and the new state becomes safely reachable.
