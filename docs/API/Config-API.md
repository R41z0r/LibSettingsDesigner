<a name="Top"></a>
<details open>
<summary><strong>Contents</strong></summary><br />

- [Overview](#overview)
- [Getting the API](#getting-the-api)
- [Top-Level Methods](#top-level-methods)
- [RegisterAddOn](#registeraddon)
- [App Options](#app-options)
- [Registration Methods](#registration-methods)
- [Legacy Bridge Methods](#legacy-bridge-methods)
- [Lookup and Navigation Methods](#lookup-and-navigation-methods)
- [Value Methods](#value-methods)
- [Reload Pending Methods](#reload-pending-methods)
- [Visibility and Enablement Methods](#visibility-and-enablement-methods)
- [Search and Stats](#search-and-stats)
- [Registration Order Example](#registration-order-example)

</details>

## [Overview][Top]

The Config API owns the settings data model:

- apps
- categories
- pages
- groups
- controls
- page/control notes
- defaults
- value reads/writes
- customized-state checks
- reset handling
- reload-pending state
- visibility and enabled-state checks
- search metadata
- legacy wrapper bridge registration

It does not render the settings center. Rendering belongs to
`addon.LibSettingsDesigner.UI`.

## [Getting the API][Top]

```lua
local addonName, addon = ...
local Config = addon.LibSettingsDesigner and addon.LibSettingsDesigner.Config
```

Always load `libs\LibSettingsDesigner\LibSettingsDesigner.xml` before the file
that uses `Config`.

## [Top-Level Methods][Top]

| Method | Purpose |
| :----- | :------ |
| `RegisterAddOn(id, opts)` | Creates or updates one settings app and returns the app object. |
| `GetAddOn(id)` | Returns a registered app by id. |
| `NormalizeID(text)` | Normalizes display-ish text into stable id-like text. Prefer explicit ids when possible. |

## [RegisterAddOn][Top]

```lua
local app = Config:RegisterAddOn(addonName, opts)
```

`addonName` should normally be the host addon's real addon id from:

```lua
local addonName, addon = ...
```

Minimal example:

```lua
local app = Config:RegisterAddOn(addonName, {
  title = "My Addon",
  settingsTitle = "My Addon Settings",
  addonFolder = addonName,
  assetRoot = "Interface\\AddOns\\MyAddon\\libs\\LibSettingsDesigner\\Assets\\",
  db = function() return MyAddonDB.profile end,
  locale = L,
})
```

Calling `RegisterAddOn` again with the same id should be treated as updating or
reusing the same app registration. Keep registration deterministic and avoid
registering the same page/control from multiple unrelated code paths.

`density` controls the initial layout only. If the density button is visible,
users can switch between compact and comfortable layouts. Provide `getDensity`
and `setDensity` when that choice should persist in SavedVariables. Set
`showDensityButton = false` for a fixed layout with no user-facing switch.

## [App Options][Top]

| Field | Type | Purpose |
| :---- | :--- | :------ |
| `title` | string | Short addon title used in dashboard/sidebar areas. |
| `settingsTitle` | string | Window title. |
| `dashboardTitle` | string | Dashboard sidebar label. |
| `icon` | string | Main addon icon texture. |
| `addonFolder` / `folder` | string | Folder name used for fallback asset paths. |
| `assetRoot` | string | Explicit path to vendored LibSettingsDesigner assets. |
| `db` | function | Returns the table used for simple `control.key` reads/writes. |
| `locale` | table | Host addon locale table. |
| `colors` / `colorTable` / `themeColors` | table/function | Optional global UI theme color overrides. Missing keys keep defaults. |
| `borders` / `themeBorders` / `borderAssets` | table/function | Optional global UI border asset overrides. Missing keys keep defaults. Use `window` / `windowBorder` for the decorative outer frame. |
| `textures` / `themeTextures` / `textureBorders` / `shapeTextures` | table/function | Optional 3-slice texture overlays for non-backdrop shape art. Missing keys keep normal backdrops only. |
| `dropdownStyle` | string | Optional `"themed"` / `"modern"` opt-in for dedicated dropdown colors and `dropdownControl` border/texture styles. Omit to preserve the established button appearance. |
| `dropdownTextOutline` | boolean | Controls the value-text outline for themed dropdowns. Only `false` disables it. |
| `inputStyle` | string | Optional `"themed"` / `"modern"` opt-in for dedicated input colors and `inputControl` border/texture styles. |
| `windowBorder` / `windowBorderArt` / `panelBorderArt` | boolean/function | Set to `false` to hide the packaged outer window art frame. |
| `density` | string/function | Initial density, `"compact"` or `"comfortable"`. |
| `getDensity(app)` / `setDensity(density, app)` | function | Read/write the user's selected density. |
| `showDensityButton` / `showDensityButton(app)` | boolean/function | Whether users can switch density; only `false` hides the button. |
| `sidebar` / `sidebarLayout` / `navigation` | table | Optional sidebar sizing, such as `rowHeight`, `dashboardHeight`, `sectionHeight`, and `iconSize`. |
| `topbar` / `header` / `topBar` | table | Configures built-in topbar controls and custom action buttons. |
| `closeButton` / `windowCloseButton` / `close` | table/function | Optional window close-button style and placement override. Missing values keep the built-in close texture and position. |
| `sidePanel` / `rightPanel` / `detailPanel` | table/boolean/function | Global default for the right page info panel. Set `false` to use full-width pages unless a page overrides it. |
| `subnav` / `subnavigation` | table/boolean/function | Global opt-in for right-panel group links. |
| `showSubnav` / `showSubnavigation` | boolean/function | Global show gate for optional right-panel group links. |
| `getSelectedCategoryPage(categoryID, app, category)` | function | Optional persisted page resolver for category tab views. |
| `setSelectedCategoryPage(categoryID, pageID, app, category, page)` | function | Optional persisted page writer for category tab views. |
| `getSize()` / `setSize(width, height)` | function | Persist settings window size. |
| `getLocked()` / `setLocked(locked)` | function | Persist whether the frame can be moved/resized. |
| `getReloadPending(app)` / `setReloadPending(pending, reason, control, app)` | function | Optional storage bridge for reload-pending state. |
| `getReloadPendingReason(app)` | function | Optional reason text that host actions can show in tooltips. |
| `dashboard` | table/function | Dashboard hero, cards, status, features, new entries. |
| `isNewTag` | function | Returns whether a tag should show a new badge. |
| `getNewTags(app)` | function | Optional snapshot of active tags for sidebar badges and dashboard statistics. Return a table keyed by string tag IDs, with `true` for active tags, including any aliases accepted by `isNewTag`. |
| `iconTextures` | table | Map `iconKey` to texture path. |
| `categoryIconTextures` | table | Map category ids/keys to texture path. |
| `pageDescriptionKeys` / `pageDescriptionLocaleKeys` | table | Map page ids/keys to locale keys for page descriptions. |
| `openLegacySettings` | function | Called by controls that should jump to legacy/Blizzard settings. |
| `blizzardSettingsRoot` | boolean | `true` registers a lightweight Blizzard Settings bridge category. |
| `blizzardSettingsTitle` | string | Title used for the Blizzard Settings bridge category. |
| `openSettings(app)` | function | Called by the Blizzard Settings bridge button. |

`profile` and `version` are host-owned metadata in the current runtime. Do not
expect automatic profile/status/version rendering from these fields unless host
addon code or a custom dashboard function explicitly reads them.

`closeButton` is opt-in. If it is omitted or a function returns `nil`, the
runtime uses the built-in close-button textures and default placement. A host
addon can set a custom text close button and anchor it with normal frame points:

```lua
closeButton = {
  style = "text",
  text = "X",
  relativeTo = "frame", -- frame, topbar, sidebar, content, or search
  point = "TOPRIGHT",
  relativePoint = "TOPRIGHT",
  offsetX = -18,
  offsetY = -18,
  size = 26,
  font = "GameFontNormalLarge",
  textColor = { 0.00, 0.78, 1.00, 0.95 },
  bgColor = { 0.00, 0.05, 0.07, 0.36 },
  borderColor = { 0.00, 0.58, 0.78, 0.46 },
}
```

## [Registration Methods][Top]

### Registration batches

Wrap a complete metadata build in a batch to sort each changed registration
array once when the outermost batch ends:

```lua
app:BeginRegistrationBatch()
app:RegisterCategory({ id = "general", title = "General" })
app:RegisterPage({ id = "general.core", category = "general", title = "Core" })
-- Register all groups, controls and notes here, including child-addon metadata.
app:EndRegistrationBatch()
```

- Search metadata normalization is reused within a registration batch; the temporary cache is released when the outermost batch ends.
- `BeginRegistrationBatch()` supports nesting. Pair every begin with an end,
  including error paths in host code that catches registration errors.
- `EndRegistrationBatch()` sorts pending categories, pages, groups, controls,
  and notes only when the outermost batch ends. An unmatched end is a no-op.
- `FlushRegistrationSorts()` orders pending arrays without ending the batch.
- `GetCategories()`, `GetPages()`, `GetPageControls()`, and `GetDefaultPageID()`
  flush pending sorting before returning ordered data. Rendering content also
  flushes pending sorting.
- `GetPage(id)` and ID maps remain immediate lookups without flushing. Direct
  array reads through returned objects can be unsorted during a batch; flush
  explicitly before relying on their order.
- Registration outside a batch keeps its immediate sorting behavior. No timer
  or client event is required by the library.

### `app:RegisterCategory(data)`

Registers a top-level sidebar/category bucket.

```lua
app:RegisterCategory({
  id = "interface",
  title = INTERFACE_LABEL or "Interface",
  order = 100,
  iconAtlas = "hud-microbutton-character-up",
})
```

Required: `id`.

Common fields: `title`, `order`, `icon`, `iconAtlas`, `iconKey`.
Use `sidebarSection`, `navSection`, or `section` to insert a small heading in
the left navigation before this category. Use `sidebarSectionTitle` /
`sectionTitle` when the section id and displayed heading should differ.

Set `tabView = { enabled = true }` on a category when clicking the sidebar
category should open one of that category's pages directly and show sibling
pages as horizontal tabs above the detail content. Boolean aliases
`pageTabs = true`, `tabs = true`, and `tabbedPages = true` are accepted for
simple opt-in.

```lua
app:RegisterCategory({
  id = "icons",
  title = "Icons",
  tabView = {
    enabled = true,
    defaultPageID = "icons.catalog",
    remember = true,
    font = "GameFontHighlight",
    gap = 12,
    paddingX = 8,
    minWidth = 44,
    maxWidth = 180,
  },
  order = 100,
})
```

When a tab category is opened, the UI resolves the selected page in this order:

1. remembered page when `remember = true`
2. `defaultPageID` / `defaultPage` / `pageID`
3. first visible page in category order

Remembered pages are stored in the open frame state. To persist them across UI
sessions, provide `getSelectedCategoryPage` and `setSelectedCategoryPage` on app
options, or `getSelectedPage` and `setSelectedPage` inside the category's
`tabView` table.

Tab-strip styling can be customized per category through `tabView` fields:
`font` / `tabFont` / `fontObject`, `gap` / `spacing` / `tabGap` /
`tabSpacing`, `paddingX` / `padX` / `tabPaddingX`, `minWidth` /
`tabMinWidth`, `maxWidth` / `tabMaxWidth`, `height` / `tabHeight`,
`textOffsetY` / `tabTextOffsetY`, `underlineHeight` /
`tabUnderlineHeight`, and `panel` / `background` / `backdrop`. Set
`panel = true` to draw a semi-transparent tab-strip background, or provide a
table with `bg` / `bgColor` and `border` / `borderColor`. Panel tables can also
set `texture`, `textureAlpha`, `textureBlendMode`, `textureColor`, and
`textureInsets` for packaged glow or divider art behind the tab buttons.

### `app:RegisterPage(data)`

Registers a page under a category.

```lua
app:RegisterPage({
  id = "interface.action-bars",
  category = "interface",
  title = "Action Bars",
  description = "Configure action bar behavior.",
  iconKey = "actionbar",
  mainToggleID = "actionBarsEnabled",
  showSubnav = true,
  order = 100,
})
```

Required: `id`, `category`, `title`.

Pages may provide `onOpen = function(page, app, state)` for host-addon side
effects such as marking a `newTagID` as seen. Keep the callback lightweight and
avoid rebuilding the settings frame from it.

When a page belongs to a tab-view category, `tabTitle` can provide a shorter tab
label than the page title. Use `tabHidden = true` or `hideTab = true` when a
page should stay addressable but not appear in that category's tab strip.

Normal settings pages use the right-side page info panel by default. Set
`sidePanel = false`, `rightPanel = false`, or `showSidePanel = false` on a page
when the page should use the full content width. Full-width pages can set
`groupColumns = 2`, `columns = 2`, or `layoutColumns = 2` to render group
sections side by side. Use `groupColumnGap` / `columnGap` to tune the gap.
Groups keep the existing `order`-first sort by default. Set
`groupSort = "title"` or `sortGroups = "title"` on the page only when groups
should sort alphabetically before falling back to `order`.

Pages with more than one visible group can show optional right-panel group
links when the wide side-panel layout is active. The default is off for
compatibility. Set `showSubnav = true`, `showSubnavigation = true`, or
`subnav = { enabled = true }` on a page to show them. Set the same fields in app
options to define the global default.

Use `layout = "info"` or `type = "info"` and table-based `content`, `blocks`,
or `infoBlocks` for help/static pages.

Use `layout = "custom"` or `type = "custom"` when a host addon needs to render
specialized content inside a LibSettingsDesigner page. Custom pages can provide
`getHeight`, `render`, `refresh`, `release`, `searchEntries`, and optional
count callbacks such as `getSettingCount` and `getCustomizedCount`; see
[Custom](../Elements/Custom.md).

### `app:RegisterGroup(pageID, data)`

Registers a heading/section inside one page.

```lua
app:RegisterGroup("interface.action-bars", {
  id = "visibility",
  title = "Visibility",
  order = 200,
})
```

Direct controls join the group with:

```lua
groupID = "visibility"
```

`modernGroup` is a wrapper/legacy alias and should be mapped through
`RegisterLegacyControl` or host wrapper code before direct registration.

Groups can set `columns` / `controlColumns` to place controls in multiple
columns inside the group. When the page itself uses `groupColumns`, a group can
set `column` / `layoutColumn` to pin itself to a page column. Use `columnGap` /
`controlColumnGap` to tune spacing.

### `app:RegisterControl(pageID, data)`

Registers a settings row/control inside a page.

Controls can set `actions`, `settingActions`, or `controlActions` to render
small right-aligned action buttons inside the row. An action may provide
`label`, `icon`, `iconAtlas`, `iconKey`, `tooltip`, `onClick`, or a `menu` /
`menuItems` / `entries` table. Use this for generic per-setting tools such as a
gear menu; keep feature-specific behavior in host-addon callbacks.

```lua
app:RegisterControl("interface.action-bars", {
  id = "actionBarMouseover",
  key = "actionBarMouseover",
  type = "toggle",
  label = "Mouseover",
  description = "Fade action bars until hovered.",
  default = false,
  requiresReload = true,
})
```

Core fields are documented in [Field Glossary](../Field-Glossary.md). Element
specific fields are documented under [Elements](../Elements/Elements.md).

### `app:RegisterPageNote(pageID, data)`

Adds note/help content to a page.

```lua
app:RegisterPageNote("interface.action-bars", {
  title = "Combat lockdown",
  text = "Some layout changes may only apply out of combat.",
  order = 10,
})
```

### `app:RegisterControlNote(controlID, data)`

Adds note/help content to a control.

```lua
app:RegisterControlNote("actionBarMouseover", {
  title = "Tip",
  text = "Use this together with opacity controls for a cleaner UI.",
  order = 10,
})
```

## [Legacy Bridge Methods][Top]

These methods are for host addons that already have settings wrapper helpers.
Feature modules should normally call the host wrapper, and the wrapper calls
LibSettingsDesigner.

| Method | Purpose |
| :----- | :------ |
| `RegisterLegacyCategory(category, data)` | Maps a legacy/Blizzard settings category to a modern category. |
| `RegisterLegacySection(section, data)` | Maps an expandable section to a modern page. |
| `RegisterLegacyControl(data)` | Converts wrapper metadata to a modern control. |

Wrapper-side example:

```lua
app:RegisterLegacyControl({
  parentSection = data.parentSection,
  id = data.id or data.var,
  key = data.var,
  type = "toggle",
  label = data.text,
  description = data.desc,
  default = data.default,
  setValue = data.func,
})
```

See [Wrapper Bridge Pattern](../Examples/Wrapper-Bridge-Pattern.md).

## [Lookup and Navigation Methods][Top]

| Method | Returns / does |
| :----- | :------------- |
| `GetCategories()` | Sorted visible categories. |
| `GetPages(categoryID)` | Visible pages, optionally filtered by category. |
| `GetPage(pageID)` | One registered page. |
| `GetPageControls(pageOrID)` | Visible controls for one page. |
| `SetDefaultPage(pageID)` | Sets the app default page. |
| `GetDefaultPageID()` | Returns the app default page id. |

Use stable ids when opening pages or wiring page cards:

```lua
ConfigUI:Open(app, "interface.action-bars", "actionBarMouseover")
```

## [Value Methods][Top]

| Method | Purpose |
| :----- | :------ |
| `GetControlValue(control)` | Reads a control value using documented resolution order. |
| `SetControlValue(control, value)` | Writes a control value using documented resolution order. |
| `GetControlDefault(control)` | Resolves a control default. |
| `IsControlCustomized(control)` | Returns whether the current value differs from default. |

Default resolution order:

1. `control.default`
2. `control.dbDefault`
3. `control.setting:GetDefaultValue()` or `control.setting:GetDefault()`

Value read order:

1. `control.setting:GetValue()`
2. `control.getSelection(control)` or `control.getSelection()`
3. `control.getValue()`
4. `opts.db()[control.key]`
5. `control.default`

Value write order:

1. `control.setting:SetValue(value)`
2. `control.setSelection(value, control)` or `control.setSelection(value)`
3. `control.setValue(value)` or `control.setValue(nil, value)`
4. `opts.db()[control.key] = value`

There is no public `app:ResetControl` or `app:ResetPage` runtime API. The UI
Defaults button resets the current page internally by resolving each visible
control default and calling `app:SetControlValue(control, default)`. Matrix
group tabs may expose the same internal reset behavior for the active group;
that action also resets visible controls only.

Use explicit getter/setter fields for nested DB values:

```lua
app:RegisterControl("bars.layout", {
  id = "scale",
  type = "slider",
  label = "Scale",
  min = 0.5,
  max = 2,
  step = 0.05,
  default = 1,
  getValue = function()
    return MyAddonDB.profile.bars and MyAddonDB.profile.bars.scale or 1
  end,
  setValue = function(value)
    MyAddonDB.profile.bars = MyAddonDB.profile.bars or {}
    MyAddonDB.profile.bars.scale = tonumber(value) or 1
    MyAddon.RefreshBars()
  end,
})
```

## [Reload Pending Methods][Top]

| Method | Purpose |
| :----- | :------ |
| `IsReloadPending()` | Returns whether the app currently has a pending UI reload. |
| `GetReloadPendingReason()` | Returns optional reason text for the reload button tooltip. |
| `SetReloadPending(pending, reason, control)` | Sets or clears the app reload-pending state. |
| `MarkReloadPending(reason, control)` | Convenience wrapper for `SetReloadPending(true, ...)`. |
| `ClearReloadPending()` | Convenience wrapper for `SetReloadPending(false)`. |

Controls can set reload-pending automatically after a successful value write:

```lua
app:RegisterControl("interface.names", {
  id = "nameplateFont",
  key = "nameplateFont",
  type = "dropdown",
  label = "Nameplate font",
  list = fontOptions,
  orderList = fontOrder,
  default = "default",
  requiresReload = true,
  reloadReason = "Nameplate font changes apply after reloading the UI.",
})
```

The UI renderer does not show reload popups by itself. Host addons that still
show their own reload confirmation popup should check `app:IsReloadPending()`
before showing another popup. If the user cancels that popup, call
`app:MarkReloadPending(reason)` and expose that state through a `topbar`
action, for example a pulsing `Reload UI` button.

## [Visibility and Enablement Methods][Top]

| Method | Purpose |
| :----- | :------ |
| `IsControlEnabled(control)` | Resolves whether a row is interactive. |
| `IsControlVisible(control)` | Resolves whether a control should render. |
| `IsPageVisible(page)` | Resolves whether a page should render. |

Use visibility gates to remove a row/page:

```lua
visibleWhen = function(control, app)
  return MyAddon.HasAdvancedMode()
end
```

Use enabled gates to keep a row visible but disabled:

```lua
parentCheck = function()
  return MyAddonDB.profile.enabled == true
end
```

## [Search and Stats][Top]

| Method | Purpose |
| :----- | :------ |
| `GetSearchResults(query, limit)` | Returns matching controls. |
| `GetStats()` | Returns counts for dashboard/status UI. |

Search returns controls. It uses control labels, ids, keys, descriptions,
owning page/group/category titles, control notes, and explicit
`control.keywords or control.searchtags`. Page `keywords` and `searchtags` are
not indexed by the current runtime.

Example:

```lua
app:RegisterControl("interface.names", {
  id = "showNicknames",
  key = "showNicknames",
  type = "toggle",
  label = "Show nicknames",
  keywords = { "alias", "display name", "social" },
  default = false,
})
```

## [Registration Order Example][Top]

```lua
local app = Config:RegisterAddOn(addonName, {
  title = "My Addon",
  settingsTitle = "My Addon Settings",
  addonFolder = addonName,
  assetRoot = "Interface\\AddOns\\MyAddon\\libs\\LibSettingsDesigner\\Assets\\",
  db = function() return MyAddonDB.profile end,
})

app:RegisterCategory({ id = "general", title = GENERAL or "General", order = 100 })

app:RegisterPage({
  id = "general.core",
  category = "general",
  title = "Core",
  description = "Main addon behavior.",
  order = 100,
})

app:RegisterGroup("general.core", {
  id = "behavior",
  title = "Behavior",
  order = 100,
})

app:RegisterControl("general.core", {
  id = "enabled",
  key = "enabled",
  groupID = "behavior",
  type = "toggle",
  label = ENABLE or "Enable",
  default = true,
})
```

[//]: # (Links)
[Top]: #Top
