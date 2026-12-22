# lingua

Compilers written as their specification, in Idyll.

> **This port is in progress.** The runtime that generated compilers stand on
> -- the lossless trees, the parser and tree builder, lookahead, rewriting,
> languages' tables, diagnostics, the query database, the language server's
> parts, the prompt, the command line, the formatter and the build -- is
> ported, with the original's tests, and so are the macros that write a
> compiler from its declaration: `syntax!`, `lang!`, `pass!`, `database!`,
> `cli!`, `mcp!`, `format!`, `repl!`, `lsp!`, `dap!` and `make!` (below).
> What Idyll changes in what they write is in
> [docs/DESIGN.md](docs/DESIGN.md#this-port-what-idyll-changes). The MiniML
> example (`examples/MiniML`) is ported with all of its tests; its `bench`
> command cannot run yet (Idyll's Glade runs out of memory before it starts).
>
> It needs `Std.Terminal`, `Std.Net`, `Std.Tls` and `Std.Http`, which come
> with Idyll pull request #87, and Idyll's macro layer (`Std.Macro`).

The syntax is an [ungrammar](https://rust-analyzer.github.io/blog/2020/10/24/introducing-ungrammar.html);
lingua writes the parser from it and gives back a lossless tree -- every byte
of the input, whitespace and comments included, and every error where it
belongs. Intermediate languages and the passes between them come next, as
declarations, with the plumbing generated.

The guides are in [docs/](docs/README.md): [the design](docs/DESIGN.md), and
one for each macro -- [languages](docs/languages.md), [passes](docs/passes.md),
[queries and drivers](docs/drivers.md), [the build](docs/build.md),
[the command line](docs/cli.md), [the language server](docs/server.md),
[highlighting](docs/highlighting.md), [the debugger](docs/debugger.md),
[the prompt](docs/repl.md), [the formatter](docs/format.md) and
[tools for agents](docs/mcp.md).

## AI disclosure

Lingua is written with AI coding agents: Anthropic's Claude, through Claude
Code. Most of the code, the tests, the documentation and the commit messages in
this repository were written by an agent, under the direction of the project's
author, who decides the design and what goes in. Read it, and rely on it, with
that in mind.

## What there is

- **`Lingua.Green`**, the lossless tree: its text and a table per property --
  kind, span, subtree size, parent -- a slot per node or token, so a whole
  tree is a handful of values rather than one per node.
- **`Lingua.Red`**, a view with offsets and parents: `range`, `children`,
  `parent`, `ancestors`, `tokenAt`, `nodeAt`.
- **`Lingua.Parser`** and **`Lingua.Build`**, the runtime a generated parser
  stands on, usable by hand. A parse is a computation in the effect
  `State (Parser k)`, run by `parsing`; what it says -- tokens, events, the
  tree -- is written into growing tables (**`Lingua.Buf`**).

  ```idris
  use Lingua.Parser (parser, parsing, open, close, advance, expect)

  sum : () -> Int ! State (Parser String)
  sum u =
    let
      root = open {String} ()
      _ = advance {String} ()
      _ = expect "num"
    in close root "Sum"

  -- parsing (parser #["num"; "num"] "eof" "error" (\(k : String) -> k)) sum
  -- answers what `sum` gave and the events it said
  ```

- **`Lingua.Ungrammar`** reads a grammar, and **`Lingua.Look`** works out the
  lookahead that decides each choice in it, `k` tokens deep at most.
- **`Lingua.Ast`**, what a typed AST's accessors are made of.
- **`Lingua.Rewrite`**, a tree written from a tree, copying only what changed
  and keeping the source's tokens between the pieces it regroups.
- **`Lingua.Lang`**, intermediate languages and the tables their programs are
  kept in; **`Lingua.Table`**, a side table a pass fills as it goes.
- **`Lingua.Diagnostic`**, what a compiler says about a program and where,
  drawn by [Nettle](https://github.com/idyll-org/Nettle), the port of
  ariadne; a pass reports with the `Report` effect and `collect` gathers it.
- **`Lingua.Query`**, a compiler's steps as queries in the style of salsa:
  each remembered, re-run only when something it read has changed, cut off
  where it answers what it did before; or a **batch**, each worked out once.
  Several keys can be asked at once, in turn or each on a thread of its own;
  queries that read each other in a circle are a `Cycle`, on one thread or
  across several; what a database worked out can be kept between runs
  (`snapshot`, `restore`) with a `Codec` over `Lingua.Data`'s `Datum`.
- **`Lingua.Lsp`**, what a language server is made of -- positions as the
  protocol counts them, the documents open, a reply to each request, what a
  tree says to an editor's colours, folds and selections -- and the server
  itself (`serve`), whose messages go through the effect `Wire`; `told`
  answers it from a list, for a test.
- **`Lingua.Mcp`**, a language's tools served to agents over the Model
  Context Protocol, one JSON value a line on standard input and output.
- **`Lingua.Decl`** and **`Lingua.Pipe`**, a declaration read as token trees
  and the parsers of them, which the macros read their calls with; and
  **`Lingua.Emit`**, between them and the compiler's tokens (`Std.Macro`):
  what a call passes through -- a type, a body -- reaches what the macro
  writes as the tokens the caller wrote, each where it was written, so an
  error in it is said there.
- **`syntax!`, `lang!` and `pass!`** (`Lingua.Macros`), a grammar, the
  languages after it and the passes between them, declared: `syntax!` writes
  the parser, the kinds and the typed tree's readers; `lang!` a language's
  tables (or, extending a grammar's, its trees) with a pattern macro per
  production; `pass!` a function per sort, with only the cases that change
  something written (see `examples/Calc`, [docs/languages.md](docs/languages.md)
  and [docs/passes.md](docs/passes.md)).
- **`database!`** (`Lingua.Database`), a compiler's queries declared -- each
  an input or a query with its body -- and written where the call is as a
  module's worth of code over `Lingua.Query` (see `examples/Session`):

  ```idris
  use Lingua.Database (database)

  database! {
    pub Session
    | input source (file : Int) : String
    | query size (file : Int) : Int = S.byteLength (querySource file)
    | persisted query total (files : Vector Int) : Int = V.sum (querySizeEach files)
  }
  ```
- **`cli!`** (`Lingua.CliMacro`), a program's command line declared: the
  `Spec`, a record of each group of options and of what each command holds,
  a type of the commands, `askTool` and `argsTool` (see `examples/Tool`,
  which runs the original's command-line tests through it).
- **`mcp!`** (`Lingua.McpMacro`), a database's tools served to agents:
  `toolsAgent`, `answerAgent`, `serveAgent` (see `examples/Session`).
- **`format!`** (`Lingua.FormatMacro`), a formatter declared against a
  grammar's rules, read back from the language `syntax!` leaves under the
  grammar's name: `formatStyle`, `formatStyleWithin`, `indentStyle` (see
  `examples/Format`).
- **`repl!`** (`Lingua.ReplMacro`), a prompt over a database: `runPrompt`,
  or `modeScratch` for a mode a command enters; coloured by the database's
  language server when `lsp!` declared one (see `examples/Session`).
- **`lsp!`** (`Lingua.LspMacro`), a language server over a database:
  `serveServer` on standard input and output (on threads, with `threaded`),
  `serveServerInTurn` for a test to tell, `tokensServer`.
- **`dap!`** (`Lingua.DapMacro`) and **`Lingua.Dap`**, a debug adapter over a
  machine a language can step: `debugToy` on standard input and output.
- **`Lingua.Repl`**, a language's prompt over
  [LineEditor](https://github.com/idyll-org/LineEditor): entries coloured as
  the server colours a file (themes, `:theme`), Tab completion, a finder for
  names on Ctrl-F, panes a key or a command opens under the line
  ([Doodle](https://github.com/idyll-org/Doodle)), the prompt's own commands
  and a language's (`:help`, `:quit`, and a `Reply` of each kind), pages,
  modes, and a history kept in a file. `run` and `runMode` take the editor,
  the language's commands, panes and modes, and how to evaluate an entry; the
  prompt does `Prompting e`: `Console`, `Terminal`, `Fs` and `Mut`, and what
  the language does.
- **`Lingua.Cli`**, a program's command line read over a `Spec` (`spec`,
  `command`, `arg`, `argWritten`, `specWith`): commands and their fields,
  flags and options (`--steps 10`, `--steps=10`, `-s10`, aliases, choices,
  defaults, values split on a separator, given again and again), what follows
  `--`, the options every command takes, a command run when none is given,
  `--version`, help for the program and each command, a bash completion
  script, and each mistake drawn against the command line. `ask` answers
  what the arguments ask for; `orExit` prints help and mistakes and ends the
  process.
- **`Lingua.Format`**, a formatter as rules against a grammar's nodes
  (`tok`, `child`, `indented`, `grouped`, `aligned`, `line`, `cut`,
  `newline`, `tight`, `nogroup`, …, gathered by `style`): `layout` lays a
  tree out within a width with [Pretty](https://github.com/idyll-org/Pretty),
  `reindent` only sets lines in, and `continuation` says what the next line
  of an unfinished entry opens with. Comments and blank lines are kept, and a
  node no rule is for is written as it was.
- **`make!`** (`Lingua.MakeMacro`) and **`Lingua.Make`**, a build over
  compilation units: the graph of units from their manifests, each unit
  compiled on a thread of its own as soon as what it depends on is done (or
  in turn), and again only when its sources or an interface it read changed;
  options and profiles, units compiled a part at a time, a link, several
  roots in one place, and dependencies fetched with a lock file. A compiler
  reads and writes through `Lingua.Make.Files`, held to its unit's sources
  and its own directory (see `examples/Build` and [docs/build.md](docs/build.md)):

  ```idris
  use Lingua.MakeMacro (make)

  make! {
    pub Toy "toy"
    | sources = ".toy"
    | manifest = "Unit"
    | compile = compileUnit
  }
  ```
- **`Lingua.Resolve`**, versions, requirements and lock files as Idyll's own
  driver reads and writes them, and dependencies that are git repositories:
  fetched into a shared cache, checked out at a branch, a tag, a commit or
  the newest release a requirement takes, and recorded in the lock file
  (`resolver`, `resolve`, `settle`, `movedBy`); git is run with
  `Std.Process`.

## Waiting on Idyll

Parts of the original that cannot be written with the same behaviour on
today's Idyll, and are left out until Idyll has what they need: pattern
synonyms over a tree (readers stand for them), modules inside a module
(`with modules`), compact regions (what crosses threads is copied), and a
handler that can look at the paths the prelude's `Fs` is asked for (the
build's compilers use `Lingua.Make.Files`). See
[docs/DESIGN.md](docs/DESIGN.md#this-port-what-idyll-changes).

## Building

```sh
idyll build
idyll test
```
