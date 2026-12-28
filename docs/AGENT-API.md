# AgentApi: a guide for agents

How a coding agent asks this image about its code: one script to the MCP `evaluate` tool, one short answer back.

This file is the text of `AgentScriptEvaluator agentGuide`. An example checks that method against `AgentApi`, so change the method first, then copy its text here.

## One script, one answer

Send a Smalltalk script as `expression` to `evaluate`, with `maxLength`, the most characters you want back. The answer is the script's last value:

- an `AgentResult`, which is what every `AgentApi` selector answers, comes back as its text;
- anything else comes back as its printString, cut at `maxLength`.

No answer is longer than 8000 characters. One that was cut ends with `[truncated: ask for less]` or `... (truncated, N more chars)`: ask for less, with a limit or a smaller depth.

```smalltalk
| api |
api := AgentApi new.
AgentResult text: 'implementors of area' , String lf , (api implementorsOf: #area) text , String lf , 'senders of area' , String lf , (api sendersOf: #area limit: 10) text
```

Ask for several things in one script, as here, instead of one call for each.

## The twelve selectors

Class and selector arguments are symbols or strings. Each selector answers an `AgentResult`. An unknown class or selector is an answer, not an exception. A selector that is not built yet answers the error `not implemented: <selector>`.

Looking up:

- `api sendersOf: #area limit: 10` (`sendersOf:limit:`): the methods that send the selector, one `Class>>selector` per line, at most the limit, project packages first.
- `api implementorsOf: #area` (`implementorsOf:`): the classes that implement the selector.
- `api referencesTo: #AgentFixtureCircle` (`referencesTo:`): the methods that refer to the class.
- `api examplesFor: #AgentFixtureCanvas` (`examplesFor:`): the gtExamples that refer to the class.
- `api classSummaryOf: #AgentFixtureCanvas` (`classSummaryOf:`): one compact block for the class: superclass, package, comment, variables, subclasses, methods.
- `api contextFor: #AgentFixtureCanvas depth: 1` (`contextFor:depth:`): the class with what is around it (senders, examples, collaborators) in one call; a larger depth goes further.

Changing and running:

- `api compile: 'answer ^ 42' in: #AgentFixtureCanvas category: 'accessing'` (`compile:in:category:`): compile a method into the class (`'Name class'` for the class side); a syntax error is the answer, and nothing is installed.
- `api defineClass: #AgentFixtureTriangle superclass: #AgentFixtureShape instanceVariables: 'base height' package: 'VitifyCode-AgentApi-Fixtures'` (`defineClass:superclass:instanceVariables:package:`): create a class, or give one that exists another superclass and other instance variables; it keeps its methods, its comment and its class side. Do not edit the class file on disk: it is not loaded again.
- `api runExample: #sampleCanvasAddsUp in: #AgentFixtureExamples` (`runExample:in:`): run one gtExample, or one test of a TestCase subclass: pass, fail or error, with the cause.
- `api runExamplesIn: #AgentFixtureExamples` (`runExamplesIn:`): run every gtExample and every SUnit test of a class, a package, a package pattern (`'VitifyCode-Pms-*'`) or several of these separated by spaces: the counts, then only the red ones. Use this to run tests instead of building a TestSuite yourself, and name the packages you are working on, not every package: a run over five seconds ends with the classes that took longest.
- `api diffSinceBaseline` (`diffSinceBaseline`): the methods and classes added, changed and removed in the image since the baseline.

A script is compiled before it runs, so a class it defines with `defineClass:` is not known yet further down the same script: name it `(Smalltalk at: #Name)` there, or use a second script.

The MCP tools:

- `api tool: 'getMethodSource' with: { 'methodReference' -> 'AgentFixtureCircle>>#area' }` (`tool:with:`): call any gtmcp tool you have, except evaluate, from a script, with the same name and the same arguments, and get its text. Use the tools for what they do (the source of a method, a package's classes, references, Lepiter pages, `findInSource` to search method sources for a text) instead of writing a loop over the image, which is slow. Several tool calls fit in one script.

## When a script fails

The tool result has `isError` set and its text starts with `Error:`. No script opens a debugger or a dialog, and none is left hanging.

- An error, a `Halt` or a `Warning` stops the script. The answer names the exception class and its message, then the receiver, the frames in project code and what to look at, when they are known.
- A script that does not compile answers `Syntax error on line N: reason` and the text of that line.
- A script that asks the user something (`UIManager default request:`, `confirm:`) answers an error saying what was asked: nobody is there.
- A script still running at the server's timeout is stopped and answers `Timeout: the script was stopped after N ms`. The next script runs as usual. The timeout is set on the server (`ClaudeMcpServer >> evaluateTimeout:`), not per call.

## What the timeout cannot stop

- A blocking primitive or FFI call cannot be stopped: while the VM is inside one (`LibC system: 'sleep 600'`, a read on a socket without a timeout), the whole image waits until the call returns. Give such calls their own limit.
- Catch `Error`, not `Exception`: the timeout arrives as an exception, and a loop that catches `Exception` around each step swallows it and is stopped late; one that retries on every exception is never stopped.
- A script that raises its own process priority to 79 or more is not stopped.
- Processes a script forks keep running after the script has answered or was stopped, and their errors are not answered.
