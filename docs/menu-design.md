# Menu design

Composition references: user-provided Miniclip recording (bottom sheet and persistent active card) and Break & Dish mockup (low-angle teal table, dark room, centered wordmark).

Visual rules: Refactoring UI's fewer borders and space-based grouping (https://refactoringui.com/), Flux's simplicity and composable components (https://fluxui.dev/docs/principles), and shadcn's drawer pattern (https://ui.shadcn.com/docs/components/drawer). Implemented natively in Godot, not web components.

The brand and primary card occupy the quiet central region; realistic table and balls frame the lower foreground. An 8-unit layout rhythm, one card border, one accent, restrained typography, no dummy features. Shared UI theme and transition durations are retained. The home scene uses a one-shot render, with no live match physics or shot clock.
