# Flutter Accessibility & Maestro Testability Standard

Every interactive component, form field, and navigation tab in Parlink must have:
1. A stable identifier following `screen.component.element` defined in `SemanticsIds`.
2. Proper semantic roles (`button`, `textField`, `selected`, `checked`).
3. Zero regressions in UI styling, animations, or business logic.
4. Clean Semantics tree without wrapping purely decorative elements.
