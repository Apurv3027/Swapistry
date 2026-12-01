# Swapistry Design & Theme Guidelines

All existing and future UI, widgets, dialogs, snackbars, and assets in this repository MUST follow the **Warm Plum & Champagne** palette defined in `lib/app/core/theme/app_colors.dart` and `lib/app/core/theme/app_theme.dart`.

## Color Palette & UI Mapping

| UI Element | Color Name | Hex | Dart Token (`AppColors`) |
|---|---|---|---|
| Primary buttons | Royal Plum | `#321B3B` | `AppColors.royalPlum` / `AppColors.primary` |
| App branding | Royal Plum | `#321B3B` | `AppColors.royalPlum` / `AppColors.primary` |
| App background | Soft Ivory | `#FAF7F2` | `AppColors.softIvory` / `AppColors.scaffoldBackground` |
| Cards | Pure White | `#FFFFFF` | `AppColors.pureWhite` / `AppColors.surface` |
| Secondary buttons | Muted Plum | `#49304F` | `AppColors.mutedPlum` / `AppColors.secondary` |
| Selected chips | Pale Lavender | `#DCD3E5` | `AppColors.paleLavender` / `AppColors.chipSelected` |
| Accent / highlights | Champagne Gold | `#D8B978` | `AppColors.champagneGold` / `AppColors.accent` |
| Secondary accent | Terracotta | `#C98262` | `AppColors.terracotta` / `AppColors.accentSecondary` |
| Success states | Sage Green | `#82958A` | `AppColors.sageGreen` / `AppColors.success` |
| Main text | Dark Plum | `#291D2D` | `AppColors.darkPlum` / `AppColors.textPrimary` |
| Secondary text | Muted Grey | `#817982` | `AppColors.mutedGrey` / `AppColors.textSecondary` |
| Borders | Warm Beige | `#E9DFD5` | `AppColors.warmBeige` / `AppColors.border` |
| Muted purple accent | Dusty Lavender | `#A58BA8` | `AppColors.dustyLavender` / `AppColors.tertiary` |

## Rules for Future UI & Functionality

1. **Never hardcode raw colors** (`Color(0x...)` or `Colors.*`) for UI surfaces, text, buttons, borders, or states when a token in `AppColors` or `Theme.of(context).colorScheme` applies.
2. **Use `AppTheme.light` defaults** wherever possible. For secondary actions, use `AppButtonStyles.secondary` (`Muted Plum #49304F`).
3. **Cards & containers** on Soft Ivory (`#FAF7F2`) backgrounds should use `AppDecorations.card(...)` (Pure White `#FFFFFF` with Warm Beige `#E9DFD5` border).
4. **Feedback & status messages** must use `AppSnackbar` (`lib/app/core/theme/app_snackbar.dart`):
   - `AppSnackbar.success(...)` -> Sage Green (`#82958A`)
   - `AppSnackbar.info(...)` -> Champagne Gold (`#D8B978`)
   - `AppSnackbar.warning(...)` -> Terracotta (`#C98262`)
   - `AppSnackbar.error(...)` -> `AppColors.error`
5. **Selected chips & pills** should use `SkillPillChip` or `Pale Lavender (#DCD3E5)` with `Dark Plum (#291D2D)` text and `Royal Plum (#321B3B)` border/check icons.
