# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project status

fUML ("Free UML tool") is an **unfinished** Qt5/C++ desktop app (started ~2014): draw UML class diagrams (classes, associations/aggregations/compositions), edit class members/functions/parameters, and generate C++ `.h`/`.cpp` files from the diagram. It was developed on Windows with Qt Creator; the `linux-build` branch makes it build and run on Linux. Expect TODOs, commented-out code and half-implemented features; check whether something actually works before relying on it.

## Build

There is no CMake and no CI. Everything is qmake (Qt 5, modules `gui widgets sql printsupport`; tests add `testlib`). Builds cleanly on Linux with Qt 5.15 (`qtbase5-dev`, `libqt5sql5-sqlite` needed at runtime). Prefer an out-of-source build dir so objects don't land in the repo.

```bash
# from repo root – builds lib/ (SyntaxChecker), then src/ and tests/ (subdirs template)
qmake fUML.pro && make
```

`lib/SyntaxChecker.pro` writes `libSyntaxChecker.so` into `src/libs/` (`DESTDIR`), and `src.pro` and the test `.pro` link from there with an rpath, so the top-level build is the supported path. Building `src/src.pro` on its own needs the library built first. `src/libs/SyntaxChecker.dll` is the old Windows build.

Known build pitfalls:
- `syntaxchecker_global.h` exists only in `src/includes/`; `lib/SyntaxChecker.pro` picks it up via `INCLUDEPATH`.
- `exe.rar` is a prebuilt Windows binary bundle, not source.

## Tests

- `tests/auto/TestDatabase/TestDatabase/` – QtTest (`tst_testdatabasetest.cpp`) for `SqlDatabase` add/remove/update of class items, data-driven via `_data()` functions. It compiles **its own copies** of `db/`, `project/`, `graphics/items/classitem.*` and `globals/`, which have drifted from `src/`. Sync them from `src/` before trusting results. Several cases hard-code `D:\Temp\test` and `\` separators, so they fail on Linux. Run with `QT_QPA_PLATFORM=offscreen` when headless.
- `tests/manuel/` – empty stubs (no `main()`), excluded from `tests/tests.pro`.
- Run one test function: `./tst_testdatabasetest test_database_addOneItem_returnsTrue` (standard QtTest CLI).

## Architecture

**Ownership chain:** `MainWindow` → `ProjectManagement` (singleton via `ProjectManager::getInstance()`, holds several open `Project`s, one active) → `Project` (owns one `GraphicsScene`, one `SqlDatabase`, one `QUndoStack`, grid settings). `TreeWidget` (project tree dock) and `ProjectManagement` stay in sync via the `activeProjectChanged` signals. `MainWindow::updateGUIForActiveProject` rewires the view/undo actions when the active project changes.

**Logging:** `MonitorManager::getInstance()` (singleton `Monitor` dock) with printf-style `logMsg(fmt, argCount, ...)`, where placeholders are `%0`, `%1`… and args are `char*`. Used everywhere instead of qDebug or exceptions.

**Data model:** `globals/properties.h` holds plain classes `GeneralProperties`, `MemberProperties`, `FunctionProperties` (owns `ParameterProperties*` list, raw `new`, deep-copied in copy ctors), and `GUIProperties`. Their `string(bool onlyNames)` methods produce the UML text shown in the class box. `ClassItem` (`graphics/items/`) is a `QGraphicsObject` that owns these. `AssociationItem` connects two `ClassItem`s via a polyline (`m_points`, with user-added breakpoints) and `LiteralItem`s for multiplicity/role/description. Literals are placed by rotating ±45° off the line ends. Association type: `ITEM_TYPE` in `globals/globals.h`.

**Scene interaction:** `GraphicsScene` handles drawing associations interactively (temp item while dragging between two classes) and redraws them when a `ClassItem` emits `itemMoving`. `GraphicsView` emits `mouseViewPressed` for placing new classes.

**Undo/redo:** every user edit goes through `QUndoCommand` subclasses in `undo/classitem/` and `undo/assoitem/` (files named `nsClassItem_*` / `nsAssociationItem_*`), pushed onto the active project's undo stack. New edit operations should follow that pattern rather than mutating items directly.

**Persistence:** a project is an XML project file `<projectPath>/<name>.pj` (name, path, scene size, grid settings; written in `MainWindow`, read in `projectLoadActionTriggered`) plus the diagram in a SQLite file `<projectPath>/<name>.sqlite`. `SqlDatabase` opens the named connection `"DBConnectionName"` freshly inside each method on purpose, because several projects share it; see the class comment in `db/sqldatabase.h`. Tables: ClassItem, GeneralProperties, MemberProperties, FunctionProperties, ParameterProperties, RelationItem, RelationPoints (column enums in the header). Items carry DB ids. After insert, `Project::set*IdAsDbId` writes the generated id back so the next save does an UPDATE instead of an INSERT.

**Code generation:** `Project::generateCode` → `GenerateCode::generate` reads `templates/ClassTemplate.tmp` from `applicationDirPath()/../templates/`. That template is a **binary `QDataStream` file** (Qt_5_3, magic `0x544D50` "TMP", version `1.0` as qreal, then a sequence of QStrings). Lines before `C_Begins_Here` are the header template, the rest the source template. Placeholders: `%CLASSNAME%`, `%NAMESPACE%`, `%PUBLIC_MEMBERS%`, `%PRIVATE_FUNCTIONS%`, …, and `CARIAGERETURN`. Output goes to `<projectPath>/SGen/`. To change a template you must re-serialize it with QDataStream; it cannot be edited as text. The writer tool ("BinaryWriter") is not in this repo.

**Command window:** `codeentry/CodeWindow` is a small command language with completion (`create class X position 100 200`, `move`/`rename`/`resize`/`delete`, and dotted setters like `Student.member.setType(int)`). Its grammar comes from the binary `templates/SyntaxTemplate.tmp`, which has the same format. `WordHighlighter` does the syntax colouring. Identifier validation is delegated to the external `SyntaxChecker` library.

**Class property dialog:** `ClassItemDialog` hosts pages (`gui/pages/`: General, Members, Functions, Display, Font). The page indices are the enum in `globals/globals.h`. Display options are a bitfield (`BIT1..BIT5`, `SET_BIT`/`GET_BIT` macros).

## Conventions

- Members are prefixed `m_` with a Hungarian hint (`m_pScene`, `m_strName`, `m_bDirty`). Doxygen `/*! \brief */` comments. Some comments are in German.
- Signals/slots use the Qt5 function-pointer `connect` syntax.
- Every new `.h`/`.cpp` must be added by hand to `HEADERS`/`SOURCES` in `src/src.pro` (and to the test `.pro` if the test needs it).
- Templates are looked up at `<exe dir>/../templates/`; `src.pro` copies `src/templates/*.tmp` there after linking (`QMAKE_POST_LINK`). The log is written to `QDir::tempPath()/Monitor.log`.
