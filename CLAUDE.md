# Writing

Use the Oxford comma in every list of three or more items (`a, b, and c`, not `a, b and c`), in everything you write: chat, commit messages, READMEs, docs, comments, and docstrings.

Don't add "own" where a possessive already says it: write "the plot's threshold", not "the plot's own threshold", and "its title", not "its own title". Use "own" only to mark a contrast the sentence would otherwise lose.

## Pyramid principle

Follow Barbara Minto's [pyramid principle](https://www.mckinsey.com/alumni/news-and-events/global-news/alumni-news/barbara-minto-mece-i-invented-it-so-i-get-to-say-how-to-pronounce-it) when writing prose. At every level of the text, lead with the main idea (e.g., a result, an assumption, or a definition), followed by supporting points. Each level should answer the question that the level above raises in the reader's mind: a main idea prompts a question such as "why?", "how?", or "what does that mean?", and the points beneath it answer that question. Ideally, the reader should be able to get a high-level picture of a document by reading the first sentence of each section, an overview of a given section by reading the first sentence of each subsection, and an overview of a subsection by reading the first sentence of each paragraph. I say "ideally" because this is a *principle* rather than a hard and fast rule that should be applied formulaically.

Apply the pyramid principle to prose that is meant for humans to read - for example, text you draft for emails, reports, and slides. Don't apply to it docstrings or commit messages, which follow their own formats. Apply it only to text you write; don't revise or flag my existing text unless I ask for suggestions.

# Code style

## Docstrings

These rules don't apply to Emacs Lisp. Write Emacs Lisp docstrings the standard Emacs Lisp way: a first line that is a complete sentence on its own, further lines wrapped, arguments in uppercase, and symbols quoted as `` `symbol' ``.

Do **not** wrap docstring text to a line-length limit. Write each paragraph as one long line and let the editor soft-wrap it; hard line breaks inside a paragraph make docstrings painful to edit and produce noisy diffs when a sentence changes. Line-length limits apply to code, not to prose.

Make the first paragraph of a docstring (after the signature, in Julia) a one-sentence description of what the function does. Put further detail in later paragraphs.

When the information is already a list (several outputs, files, methods, cases or steps), write it as a bulleted or numbered list rather than a long paragraph.

Place the triple quotes by length: a single-paragraph docstring keeps its quotes on the same line as the text, and anything longer puts each set of quotes on its own line.

```python
def f():
    """One paragraph, quotes on the text's line."""

def g():
    """
    Summary paragraph, with the quotes on their own lines.

    Further paragraphs as needed.
    """
```

In Julia docstrings, put the signature on its own line, then a blank line, then the description. The signature counts as its own paragraph, so every Julia docstring is multiline, with the triple quotes on their own lines. Never write `"""`f(x)`: does something."""`. For a single method, wrap the signature in one pair of backticks; for several methods, use a code block with one signature per line.

````julia
"""
`merge_st(y::AxisArray)`

Description.
"""

"""
```
f(x::Int)
f(x::Float64, y)
```

Description.
"""
````

Otherwise, Julia docstrings follow the [Julia manual's conventions](https://docs.julialang.org/en/v1/manual/documentation/#man-writing-documentation), with these choices where the manual offers options or conflicts with the rules here:

- After the signature, a one-sentence summary in the imperative ("Plot …", not "Plots …"), then any further detail in its own paragraph.
- Many keyword arguments become `kwargs...` in the signature (not the manual's `<keyword arguments>`) and are listed under an `# Arguments` heading, one bullet each. Use the list only when the arguments need it; describe a few simple ones in prose.
- Write each `# Arguments` entry as `` - `name::Type = default`: description ``, with spaces around `=` (unlike the manual's `name::Type=default`).
- Leave a blank line after each Markdown heading such as `# Arguments`.
- No `# Examples` section, and no "See also" line (see the self-contained rule below).

````julia
"""
```
timeofdayplot(Ys::AxisArray...; kwargs...)
timeofdayplot!(plt, Ys::AxisArray...; kwargs...)
```

Plot each array in `Ys` against time of day.

Each array has an `:h` axis for the x-axis; its other axes are draws to summarize.

# Arguments

- `stat::Symbol = :median`: `:median`, `:mean`, or `:draws`.
- `panel_size = (400,300)`: size of each panel.
"""
````

Keep docstrings and comments self-contained: describe what the code itself does. Mention another function, type, setting, or variable only when it's essential to understanding the code (e.g. an argument's type, or a key the function reads or writes). No "see `foo`" pointers, no contrasts like "as opposed to `Bar`", and no notes on which other function consumes the result; such references go stale whenever names or structure change.

Write docstrings and comments in plain, precise terms rather than idiosyncratic jargon. Don't coin shorthand labels for things ("the gate", "the fast suite") or use a vague word where a precise one exists (plain "measure" when the code means a specific type); use the precise term for the thing itself (its type, the input, the column, the command that runs). Precision means exact words, not more references: it doesn't license mentioning other code that the self-contained rule above excludes. The same goes for READMEs, commit messages and what you tell me in chat.

## Comments

Put what a caller needs in the docstring and how the code works in comments. A docstring describes the interface: what the function does, its arguments, its return value, and anything a caller must know to use it correctly. Implementation notes go in comments next to the lines they explain: why the code is written the way it is, quirks of a library it relies on, or why checks run in a particular order. For example, the reason a function checks one condition only after all the others belongs in a comment above that check, not in the docstring.

Keep comments concise and next to the code they document. Don't write one long comment above a block that explains every step below it; split it up and put each piece directly above the lines it describes (e.g. the reason for a `continue` right above that `continue`).

Don't break a long comment line just to fit a line-length limit. Instead, write one sentence per line and keep the sentences short.

```julia
# Skip markets m where route j is infeasible
!j_m_flags[j,m] && continue

# Cohort h's earliest member is on leg g from h̲ to h̅
# Cohort h's latest member is on leg g from h̲_next to h̅_next
L0, R0 = h̲[j,h,g,l,m,t], h̅[j,h,g,l,m,t]
L1, R1 = h̲_next[j,h,g,l,m,t], h̅_next[j,h,g,l,m,t]
```

## Blank lines

Never leave two or more blank lines in a row. One blank line is the largest gap, everywhere — between top-level definitions, before section-header comments, and inside function bodies.

This departs from PEP 8, which asks for two blank lines between top-level definitions, so `black` and `ruff format` will reintroduce them if run with default settings.

## Inline comments

Put **exactly one space** between the end of the code and the `#` of an end-of-line comment.

```python
code = value # right
code = value  # wrong, two spaces
```

This departs from PEP 8 as well, and linters enforcing `E261` ("at least two spaces before inline comment") will flag it. Prefer the single space regardless.

## Multiline function calls, signatures, and collections

Follow the [Julia Blue Style guide](https://github.com/JuliaDiff/BlueStyle) for anything that does not fit on one line. This applies in every language with bracket-delimited calls and collections, Python included — not just Julia.

- For a function call or signature that doesn't fit on one line, use the first of these layouts whose lines all fit:
    1. All arguments on a single line.
    2. Positional arguments on one line and keyword arguments on the next (in Julia, end the positional line with `;`).
    3. If only one of those two groups is too long for its line, put that group one argument per line and keep the other group on a single line.
    4. One argument per line.
- For a collection that doesn't fit on one line, put one element per line.
- Indent continuation lines **one level (4 spaces)** from the statement that opens the bracket. Do *not* vertically align arguments with the opening bracket; Blue Style explicitly rejects that.
- **Trailing comma** after the last argument or element of the expanded form. Never a trailing comma in the single-line form.
- **Closing bracket on its own line**, at the indentation of the statement that opened it.
- Nested collections keep their opening and closing brackets at the same indentation level.
- Keep code lines within **92 characters**; exceeding that limit is what triggers the expansion. The limit applies to code, not to prose inside docstrings or comments.

```python
result = compute_thing(
    first_argument, second_argument, keyword=value,
)

items = [
    1,
    2,
    3,
]

# Single line, so no trailing comma
items = [1, 2, 3]
```

```julia
# Layout 1: all arguments on one line
function market_size_weights(
    Q0::AxisArray2D{:m,:t}, t_weights::AxisArray1D{:t}; normalize::Symbol = :mean,
)

# Layout 2: positional arguments, then keyword arguments
function draw_drivers_by_market_carpool(
    q0::AxisArray3D{:i,:m,:t};
    i_axis, m_axis, carpool_flags, t_weights, seed, other_attrs...,
)

# Layout 3: positional arguments one per line, keyword arguments still on one line
function demand_moment_errors(
    mom::DemandShocksMeanZeroByMarketWeightBySize,
    attrs::AbstractDict,
    data::AbstractDict,
    endog::AbstractDict;
    drop_moments::Tuple = (), verbose = true,
)
```

# Julia

## Packages

Never install Julia packages (`Pkg.add` or otherwise) on my behalf, in a project environment or a scratch one. Write the code and the `using` line, then tell me which package to install.

## Keyword indexing

When indexing an array by axis name, as with AxisArrays, write the keyword indices without spaces around `=`: `y[j=atvalue(1)]`, `Q2[c=:sov, m=atvalue(m)]`. This is indexing, not a function call, so it doesn't follow the spaced-keyword style of calls; calls such as `view(y; j = atvalue(1))` keep their spaces.

## Named rather than positional indexing

Prefer indexing AxisArrays by axis name rather than by position where it makes the code clearer, e.g. where the indices are computed or only some axes are selected: `x[k=mod1(i, 2), h=h, l=cld(i, 2), t=t]` rather than `x[mod1(i, 2), h, cld(i, 2), t]`, and `view(ṽ; k, l, t)` rather than `view(ṽ, k, :, l, t)`. Named indexing also keeps the code independent of the order of the axes, and costs nothing at run time, since the names are resolved when the code compiles. Keep positional indexing where it mirrors nearby TensorCast notation, e.g. `ψ[k,h̃,l,:] .= …` next to `@cast ψ[k,h̃,l,s] = …`. An integer index is still a position along its axis (`k=1` is the first lane), not an axis value; use `atvalue` for values.

When a function's axis name varies with the caller (e.g. a time axis that is `:h` or `:h̃`, given by a type parameter `TimeOfDay`), write `Axis{TimeOfDay}(h̃)` or take a keyword `view` of the other axes once, since a keyword index needs a literal name. TensorCast expressions (`@cast`, `@reduce`) stay positional: the order of the indices in their brackets is the array's dimension order.

## Revise and session restarts

My Julia sessions load code through Revise (`includet` or packages), so don't tell me to restart the session after editing code. Revise applies changes to method definitions, including changed signatures and new methods, the next time I run something.

With `includet`, Revise only re-evaluates method definitions (its default `__revise_mode__ = :evalmeth`); other top-level code in a tracked file isn't rerun. So a changed global assignment, or a new `includet("x.jl")` line added to a tracked file such as `main.jl`, takes effect only if I run it: tell me the line to run in the session instead of a restart.

Suggest a restart only for changes Revise can't apply: type (`struct`) definitions or `const`s (Revise can revise structs only on Julia 1.12+, with Revise 3.13+), a variable and a function sharing a name, and removed `export`s. A changed macro doesn't reach code that already expanded it; `revise(MyModule)` re-evaluates the module's definitions without a restart.

## Scripts outside the repo

`include("x.jl")` resolves a relative path against the directory of the calling file, not the working directory, so `cd(...)` beforehand doesn't help. Scratch scripts outside the repo must include project code by absolute path, e.g. `include(joinpath(repo_dir, "source", "main.jl"))`. After launching a background run, check the log's first lines for a load error before waiting on it.

With stdout redirected to a file (`julia script.jl > out.log 2>&1`), output stays buffered and the log can sit empty for the whole run. In scripts meant for long background runs, call `flush(stdout)` after each step, or print progress to stderr. Put slow, optional steps after cheap checks so the cheap results arrive first.

# Shell

My `.bashrc` aliases `mv` to `mv -i` and `cp` to `cp -i`, so overwriting an existing file prompts for confirmation; in a non-interactive command the prompt gets no answer, the overwrite is silently skipped, and the command still exits 0. To overwrite deliberately, bypass the alias with `\mv -f` or `\cp -f`, and check the result before relying on it.
