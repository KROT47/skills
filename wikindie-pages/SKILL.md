---
name: wikindie-pages
description: >-
  Creates and moves Wikindie pages as Markdown files under wiki/ in the current
  checkout or task worktree, including leaf pages, index pages, nesting, images, and stable page ids. Use when adding,
  nesting, renaming, or moving a wiki page, _Index.md, page frontmatter, or
  Markdown files in the workspace, and when adding an image to a page.
---

# Wikindie pages on disk

- Use `wiki/` in the current checkout or task worktree as the wiki root.
- All page paths below are relative to it.
- Write pages as Markdown in that directory.

## Create

When creating a page, run this in the checkout or task worktree. The script path is relative to this skill:

```bash
scripts/new_page.sh --parent-dir wiki/Guide --name "My Notes"
```

`--parent-dir` is the directory that will contain the page. `--name` is the page name.

## Page id


- A missing id is filled in on the first tree or page read, and the file is rewritten. You do not know the id until that happens.
- A short, uppercase, or otherwise invalid id is discarded on that read and replaced.
- Keep the id when the file moves. Attachments live at `.wikindie/attachments/<id>/` and follow the id. The API rejects an id change. A hand edit that swaps one valid id for another is stored as-is and leaves the old attachment directory behind.
- Two pages with the same id both appear in the tree, and lookup by id fails with a conflict. A copy needs a new id.

The first read may reorder frontmatter and insert a blank line. Leave that rewrite in place.

`title` is optional. The sidebar uses it when set, and otherwise the last path segment. Keep the date of a dated file name out of it: `26_05_02_PLAN.md` has the title `PLAN`. A heading in the body is the body, not the title.

Other frontmatter the app reads: `icon` (an emoji, or a legacy name such as `project`), `order` (a number; lower values come first, then title), `hidden: true` (omitted from the tree, still opened by path). `_AGENT.md` is always hidden. Set `kanban: true` only on a board.

Frontmatter is valid YAML at the top of the file. Broken YAML is not metadata: the page still appears under its filename, and a later read can prepend a new id and leave the broken block in the body.

## Leaf and index

The page path is the slash path without `.md` and without a trailing `/_Index`.

| Kind | File | Page path |
| --- | --- | --- |
| Leaf | `Notes.md` | `Notes` |
| Index | `Guide/_Index.md` | `Guide` |

The index filename is exactly `_Index.md`. A directory without that file is not a page. On a case-insensitive disk the wrong case is the same file and also shows up as an extra child, so use this spelling.

There is no page for the space root. Do not put `_Index.md` at the wiki root.

An index is stored at `Guide/_Index.md`. Its children are siblings of `_Index.md`.

## Nesting

A directory is a parent only when it contains `_Index.md`. Without that file, its Markdown children are lifted to the nearest real parent, often the space root, and the directory path itself does not open.

`Loose/Orphan.md` is the page `Loose/Orphan`. `Loose` is not a page, and the tree does not nest Orphan under it.

Every ancestor that should appear as a parent has its own index:

```text
Guide/_Index.md
Guide/Start.md
Guide/Deep/_Index.md
Guide/Deep/Topic.md
```

`Guide/Start` is a leaf. `Guide/Deep` is an index because it has a child.

Keep one storage file per page. `Page.md` and `Page/_Index.md` together produce two tree nodes with the same path; opening the path loads the index.

To add the first child under a leaf, convert the leaf, then create the child with `scripts/new_page.sh`. A child created while `Parent.md` still exists is not nested under Parent.

```bash
mkdir -p Parent
mv Parent.md Parent/_Index.md
```

The rename keeps the id. The file is now one directory deeper, so add one `../` to each relative link in it. Moving an existing page under a leaf with `scripts/mv.sh` does all of this for you.

## Sections

Sections are not pages. Reference them from the page that owns them:

```yaml
sections:
  - title: Notes
    path: _sections/notes.md
```

The section path is relative to the page path. The `_sections` directory is skipped by the tree.

- On an index, the file is inside the page directory: `Guide/_sections/notes.md`.
- On a leaf, it is a sibling of the page file: `Sectioned.md` next to `Sectioned/_sections/notes.md`.

## Images

Put the image next to the Markdown file that shows it and link to it by a relative path. Other Markdown viewers read the same link:

```markdown
![Alt text](./image.png)
```

A running Wikindie moves the image to `.wikindie/attachments/<page id>/` a few seconds after the last change and updates the link, for example to `![Alt text](../.wikindie/attachments/pg_.../image.png)`. Keep that link and leave the image there. To replace the picture, write the new file over the one the link names.

Where no Wikindie watches the files, as in most task worktrees, the image stays next to the page. That is a finished state: commit both files.

- Supported types: png, jpg, jpeg, gif, webp, avif, svg.
- In a section, the link is relative to the section file.
- `/api/attachments/...` and `blob:` addresses work only inside the app. Write a relative path instead.

## Move

Always move and rename pages with this script. It takes sections and children along and updates links in the whole wiki, image links included:

```bash
scripts/mv.sh --from wiki/NOTES.md --parent-dir wiki/Guide
scripts/mv.sh --from wiki/Guide/Deep --parent-dir wiki --name Shallow
```

`--from` is a leaf file or an index directory. `--parent-dir` is the wiki root or a page; a leaf parent becomes an index page. Without `--name` the page keeps its name. To rename in place, pass the current directory as `--parent-dir`.

- The id stays, and with it `.wikindie/attachments/<id>/`. Leave that directory where it is.
- An image next to a leaf stays in its old directory, and the link follows it.
- Links from files outside `wiki/` are not updated. Search the repository for the old path and fix them.
- When a second page is required, create it with `scripts/new_page.sh`. A copied file would repeat the id.

## Check

After a move, read the script's `updated` lines and search the repository for the old path: no link may still name it.

The tree lists the page under its index ancestors. Opening the page path returns the same id, `index: false` for a leaf and `index: true` for an index, and the path without `.md` or `/_Index`.
