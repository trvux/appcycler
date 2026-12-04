# Settings UI design rules

Status: draft. The Settings window follows the look of Rex Settings (references in
`docs/settings-ui-reference/`). Numbers marked **provisional** are confirmed with the owner at the
step that first uses them, then the mark is removed.

## How we build it

One piece at a time, in this order. Each step is built, screenshotted in light and dark, compared
with the references, and approved by the owner before the next step starts.

1. Window frame: sidebar, search field, icon tiles, groups, title bar
2. Cards and rows: group heading, card, row, toggle, popup, pill button
3. Picture tiles: appearance choices with a selection ring
4. Shortcuts pane
5. Light and dark pass over the whole window

## Window

- Sidebar on the left, material background, divider between sidebar and content.
- Content title in the title bar area: the pane name, semibold.
- Sidebar groups are separated by empty space, not by lines.
- The selected sidebar item has a soft rounded background and a semibold label.

## Components

| Component | Rule |
|---|---|
| Icon tile | Rounded square, one colour (or gradient) per pane, white SF Symbol, hairline light border |
| Group | Bold heading sits above the card, outside it |
| Card | Soft fill (primary at low opacity), large corner radius, rows inside separated by thin lines |
| Row | Title (and optional description) on the left, one control on the right |
| Note | Small secondary text below the card, optional (i) icon |
| Picture tile | Illustration on a coloured tile, label below; selected = thick accent ring and bold label, others = dim label |
| Segmented choice | Grey track, selected segment lifted, icon plus label |
| Pill button | Grey capsule, used for actions such as Reset or Check Now |
| Toggle | System switch, accent colour when on |
| Popup | Current value with an up/down chevron, right-aligned |

## Tokens (provisional)

| Token | Value |
|---|---|
| Card corner radius | 18 pt |
| Icon tile size / radius | 28 pt / 8 pt |
| Sidebar width | 210 pt |
| Window size | 760 x 540 pt |
| Card fill | primary at 5% opacity |
| Selection ring | accent colour, thick (width decided at step 3) |

## Rules

- Every control lives on the right of its row. Nothing is centred inside a card.
- Only one accent colour. Colour belongs to icon tiles and the selection ring.
- Every existing setting stays reachable and keeps working. Moving a setting is fine, dropping one is not.
- System colours and materials only, so light and dark work without extra code.
- No new pane or setting without an issue.

## Review checklist for each step

- [ ] Built with `./scripts/build-app.sh` and opened
- [ ] Screenshot in light mode
- [ ] Screenshot in dark mode
- [ ] Compared side by side with the Rex reference
- [ ] Every setting touched still works
- [ ] Owner approved
- [ ] Tokens table updated if a number changed

## References

- `docs/settings-ui-reference/rex-interface.png`: sidebar, picture tiles, segmented choice, popup
- `docs/settings-ui-reference/rex-themes.png`: picture tiles in a scrolling row, section with a "New" link
- `docs/settings-ui-reference/rex-shortcuts.png`: filter field, key-cap buttons, Record Shortcut
