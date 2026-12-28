"
Evaluates one Smalltalk script for an agent and answers an `AgentResult`. It is the logic behind the MCP `evaluate` tool, in a class that examples can exercise.

- `AgentScriptEvaluator new evaluate: aString` compiles and runs the script and answers the printString of its last value as an `AgentResult`. A script whose last value is already an `AgentResult` (what every `AgentApi` selector answers) gets that result back as it is.
- `maxLength:` cuts a longer printString and says how many characters are missing. Whatever it is set to, no answer is longer than `AgentResult maxTextSize`.
- No exception of the script escapes. An `Error`, a `Halt`, a `Warning` and any other exception that is not a `Notification` stop the script and come back as an error `AgentResult` that names the exception class: the text of `AgentErrorSummary fromException:` when that names it, the line `Class: message` otherwise. Notifications that only inform, a `Deprecation` included, are left alone and the script goes on.
- Nothing opens and nobody is asked, in a headless image or one with windows: no debugger, no dialog to correct the source or declare a name. A script that asks the user something (`UIManager default request:`, `confirm:`, a choice) gets an error saying what was asked, because nobody is there to answer. `inform:` is not a question and the script goes on.
- A script that does not compile comes back as `Syntax error on line N: reason`, followed by the text of that line.
- `timeout:` takes a `Duration`. A script still running after it is stopped and answered as an error, and the next script runs as if nothing had happened. `AgentScriptEvaluator defaultTimeout` is twenty minutes, because the callers that exist today run whole test suites through the `evaluate` tool and wait that long; an agent should ask for much less.

## What the timeout cannot stop

The timeout is `valueWithin:onTimeout:`: a watchdog process, at priority 79, signals `TimedOut` in the process that runs the script. That stops Smalltalk code, a tight loop such as `[ true ] whileTrue` and a wait on a `Semaphore` or a `Delay` included. Three things it cannot stop:

- **A blocking primitive or FFI call cannot be stopped.** While the VM is inside one (`LibC system: 'sleep 600'`, a blocking read on a socket or a pipe opened without a timeout), no Smalltalk process runs, the watchdog included. The whole image waits until the call returns. Give such calls their own limit, or do not make them.
- A script that raises its own priority to 79 or more is never pre-empted by the watchdog.
- `TimedOut` is a `Notification`. A script that catches `Exception` around every step of a loop (`[ ... ] on: Exception do: [ ... ]` inside `whileTrue`) swallows it and keeps going. The evaluator signals again every 100 ms until the script is out, so such a script is stopped late, not never; one that retries on every exception is not stopped at all. Catch `Error`, not `Exception`.

Processes that a script forks are not the script: they keep running after it has answered or was stopped.
"
Class {
	#name : 'AgentScriptEvaluator',
	#superclass : 'Object',
	#instVars : [
		'maxLength',
		'timeout'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'documentation' }
AgentScriptEvaluator class >> agentGuide [
	"The guide for agents, as markdown: how to send a script, the twelve AgentApi selectors with one line each, what an error looks like and what the timeout cannot stop. docs/AGENT-API.md is this text; AgentScriptEvaluatorExamples>>guideListsEverySelector keeps it in step with AgentApi"
	^ String lf join: #(
		'# AgentApi: a guide for agents'
		''
		'How a coding agent asks this image about its code: one script to the MCP `evaluate` tool, one short answer back.'
		''
		'This file is the text of `AgentScriptEvaluator agentGuide`. An example checks that method against `AgentApi`, so change the method first, then copy its text here.'
		''
		'## One script, one answer'
		''
		'Send a Smalltalk script as `expression` to `evaluate`, with `maxLength`, the most characters you want back. The answer is the script''s last value:'
		''
		'- an `AgentResult`, which is what every `AgentApi` selector answers, comes back as its text;'
		'- anything else comes back as its printString, cut at `maxLength`.'
		''
		'No answer is longer than 8000 characters. One that was cut ends with `[truncated: ask for less]` or `... (truncated, N more chars)`: ask for less, with a limit or a smaller depth.'
		''
		'```smalltalk'
		'| api |'
		'api := AgentApi new.'
		'AgentResult text: ''implementors of area'' , String lf , (api implementorsOf: #area) text , String lf , ''senders of area'' , String lf , (api sendersOf: #area limit: 10) text'
		'```'
		''
		'Ask for several things in one script, as here, instead of one call for each.'
		''
		'## The twelve selectors'
		''
		'Class and selector arguments are symbols or strings. Each selector answers an `AgentResult`. An unknown class or selector is an answer, not an exception. A selector that is not built yet answers the error `not implemented: <selector>`.'
		''
		'Looking up:'
		''
		'- `api sendersOf: #area limit: 10` (`sendersOf:limit:`): the methods that send the selector, one `Class>>selector` per line, at most the limit, project packages first.'
		'- `api implementorsOf: #area` (`implementorsOf:`): the classes that implement the selector.'
		'- `api referencesTo: #AgentFixtureCircle` (`referencesTo:`): the methods that refer to the class.'
		'- `api examplesFor: #AgentFixtureCanvas` (`examplesFor:`): the gtExamples that refer to the class.'
		'- `api classSummaryOf: #AgentFixtureCanvas` (`classSummaryOf:`): one compact block for the class: superclass, package, comment, variables, subclasses, methods.'
		'- `api contextFor: #AgentFixtureCanvas depth: 1` (`contextFor:depth:`): the class with what is around it (senders, examples, collaborators) in one call; a larger depth goes further.'
		''
		'Changing and running:'
		''
		'- `api compile: ''answer ^ 42'' in: #AgentFixtureCanvas category: ''accessing''` (`compile:in:category:`): compile a method into the class (`''Name class''` for the class side); a syntax error is the answer, and nothing is installed.'
		'- `api defineClass: #AgentFixtureTriangle superclass: #AgentFixtureShape instanceVariables: ''base height'' package: ''VitifyCode-AgentApi-Fixtures''` (`defineClass:superclass:instanceVariables:package:`): create a class, or give one that exists another superclass and other instance variables; it keeps its methods, its comment and its class side. Do not edit the class file on disk: it is not loaded again.'
		'- `api runExample: #sampleCanvasAddsUp in: #AgentFixtureExamples` (`runExample:in:`): run one gtExample, or one test of a TestCase subclass: pass, fail or error, with the cause.'
		'- `api runExamplesIn: #AgentFixtureExamples` (`runExamplesIn:`): run every gtExample and every SUnit test of a class, a package, a package pattern (`''VitifyCode-Pms-*''`) or several of these separated by spaces: the counts, then only the red ones. Use this to run tests instead of building a TestSuite yourself, and name the packages you are working on, not every package: a run over five seconds ends with the classes that took longest.'
		'- `api diffSinceBaseline` (`diffSinceBaseline`): the methods and classes added, changed and removed in the image since the baseline.'
		''
		'A script is compiled before it runs, so a class it defines with `defineClass:` is not known yet further down the same script: name it `(Smalltalk at: #Name)` there, or use a second script.'
		''
		'The MCP tools:'
		''
		'- `api tool: ''getMethodSource'' with: { ''methodReference'' -> ''AgentFixtureCircle>>#area'' }` (`tool:with:`): call any gtmcp tool you have, except evaluate, from a script, with the same name and the same arguments, and get its text. Use the tools for what they do (the source of a method, a package''s classes, references, Lepiter pages, `findInSource` to search method sources for a text) instead of writing a loop over the image, which is slow. Several tool calls fit in one script.'
		''
		'## When a script fails'
		''
		'The tool result has `isError` set and its text starts with `Error:`. No script opens a debugger or a dialog, and none is left hanging.'
		''
		'- An error, a `Halt` or a `Warning` stops the script. The answer names the exception class and its message, then the receiver, the frames in project code and what to look at, when they are known.'
		'- A script that does not compile answers `Syntax error on line N: reason` and the text of that line.'
		'- A script that asks the user something (`UIManager default request:`, `confirm:`) answers an error saying what was asked: nobody is there.'
		'- A script still running at the server''s timeout is stopped and answers `Timeout: the script was stopped after N ms`. The next script runs as usual. The timeout is set on the server (`ClaudeMcpServer >> evaluateTimeout:`), not per call.'
		''
		'## What the timeout cannot stop'
		''
		'- A blocking primitive or FFI call cannot be stopped: while the VM is inside one (`LibC system: ''sleep 600''`, a read on a socket without a timeout), the whole image waits until the call returns. Give such calls their own limit.'
		'- Catch `Error`, not `Exception`: the timeout arrives as an exception, and a loop that catches `Exception` around each step swallows it and is stopped late; one that retries on every exception is never stopped.'
		'- A script that raises its own process priority to 79 or more is not stopped.'
		'- Processes a script forks keep running after the script has answered or was stopped, and their errors are not answered.' )
]

{ #category : 'accessing' }
AgentScriptEvaluator class >> defaultMaxLength [
	"Characters of a printString kept in an answer when nobody says otherwise: all an AgentResult may hold"
	^ AgentResult maxTextSize
]

{ #category : 'accessing' }
AgentScriptEvaluator class >> defaultTimeout [
	"Long, because today's callers run whole test suites through the evaluate tool and wait up to twenty minutes for the answer"
	^ 20 minutes
]

{ #category : 'private' }
AgentScriptEvaluator >> compileErrorTextFor: aCodeError script: aString [
	"The line, the compiler's reason, and the text of that line"
	| position line lines |
	position := aCodeError position ifNil: [ 1 ].
	line := self lineNumberAt: position in: aString.
	lines := aString lines.
	^ String streamContents: [ :stream |
		stream
			nextPutAll: 'Syntax error on line ';
			print: line;
			nextPutAll: ': ';
			nextPutAll: aCodeError messageText asString.
		(line between: 1 and: lines size) ifTrue: [
			stream
				lf;
				nextPutAll: (lines at: line) ].
		(self undeclaredClassNameIn: aCodeError) ifNotNil: [ :name |
			stream
				lf;
				nextPutAll: 'A script is compiled before it runs: if it defines ';
				nextPutAll: name;
				nextPutAll: ' itself, name it (Smalltalk at: #';
				nextPutAll: name;
				nextPutAll: ') here, or use a second script.' ] ]
]

{ #category : 'private' }
AgentScriptEvaluator >> errorResultFor: anException script: aString [
	"Sent inside the handler, while the stack of the exception is still there. Nothing may escape from here, so a failure while describing the failure falls back to the plain line"
	^ AgentResult error: ([ (self isCompileError: anException of: aString)
			ifTrue: [ self compileErrorTextFor: anException script: aString ]
			ifFalse: [ self errorTextFor: anException ] ]
		on: Error
		do: [ :error | error return: (self lineFor: anException) ])
]

{ #category : 'private' }
AgentScriptEvaluator >> errorTextFor: anException [
	"AgentErrorSummary's text when it names the exception class; the plain line when it does not, or when making the summary fails"
	| summary |
	(self isUserRequest: anException) ifTrue: [
		^ 'The script asked for user input, and nobody is there to answer: ' , anException messageText asString ].
	summary := [ (AgentErrorSummary fromException: anException) asAgentText ]
		on: Error
		do: [ :error | error return: '' ].
	^ (summary includesSubstring: anException class name)
		ifTrue: [ summary ]
		ifFalse: [ self lineFor: anException ]
]

{ #category : 'evaluating' }
AgentScriptEvaluator >> evaluate: aString [
	"Run the script and answer an AgentResult: its last value, what went wrong, or that it was stopped at the timeout"
	| script insistent |
	script := [ self evaluateWithoutTimeout: aString ].
	insistent := self signalTimeoutAgainFor: script in: Processor activeProcess.
	^ [ script valueWithin: timeout onTimeout: [ self timeoutResult ] ]
		ensure: [ insistent terminate ]
]

{ #category : 'private' }
AgentScriptEvaluator >> evaluateWithoutTimeout: aString [
	"Printing the value is inside the handler too: a printOn: that fails is the script's failure. What is not a failure is passed on: the TimedOut of the timeout, and notifications whose default action lets the script go on. A Deprecation is resumed here, because its default action raises a warning in an image set that way"
	^ [ self resultFor: (self valueOf: aString) ]
		on: Exception
		do: [ :exception |
			(self isFailure: exception) ifTrue: [
				exception return: (self errorResultFor: exception script: aString) ].
			(exception isKindOf: Deprecation) ifTrue: [ exception resume: nil ].
			exception pass ]
]

{ #category : 'initialization' }
AgentScriptEvaluator >> initialize [
	super initialize.
	maxLength := self class defaultMaxLength.
	timeout := self class defaultTimeout
]

{ #category : 'private' }
AgentScriptEvaluator >> isCompileError: anException of: aString [
	"The compiler refused the script itself, not some other source the script compiled"
	^ (anException isKindOf: OCCodeError) and: [ anException sourceCode = aString ]
]

{ #category : 'private' }
AgentScriptEvaluator >> isFailure: anException [
	"Everything that would open a debugger, ask the user or stop the image if nobody handled it: an Error, a Halt, any other exception that is not a Notification, a Warning, and a question to the user. A Deprecation is a Warning, but not a failure"
	(anException isKindOf: Notification) ifFalse: [ ^ true ].
	(anException isKindOf: Deprecation) ifTrue: [ ^ false ].
	^ (anException isKindOf: Warning) or: [ self isUserRequest: anException ]
]

{ #category : 'private' }
AgentScriptEvaluator >> isUserRequest: anException [
	"Every UIManager signals ProvideAnswerNotification before it asks the user (request:, confirm:, a choice, opening a debugger) and goes on to ask when nobody answers. inform: signals it too, and that is no question"
	(anException isKindOf: ProvideAnswerNotification) ifFalse: [ ^ false ].
	^ [ (anException signalerContext selector beginsWith: 'inform') not ]
		on: Error
		do: [ :error | error return: true ]
]

{ #category : 'private' }
AgentScriptEvaluator >> lineFor: anException [
	"'ZeroDivide', or 'Warning: careful' when the exception has a message of its own"
	| name message |
	name := anException class name asString.
	message := [ anException messageText ifNil: [ '' ] ] on: Error do: [ :error | error return: '' ].
	^ (message isEmpty or: [ message = name ])
		ifTrue: [ name ]
		ifFalse: [ name , ': ' , message ]
]

{ #category : 'private' }
AgentScriptEvaluator >> lineNumberAt: aPosition in: aString [
	"Lines end with lf, cr or cr lf"
	| line |
	line := 1.
	1 to: (aPosition - 1 min: aString size) do: [ :index |
		| character |
		character := aString at: index.
		(character = Character lf
			or: [ character = Character cr and: [ index = aString size or: [ (aString at: index + 1) ~= Character lf ] ] ])
				ifTrue: [ line := line + 1 ] ].
	^ line
]

{ #category : 'accessing' }
AgentScriptEvaluator >> maxLength [
	"Characters of a printString kept in the answer"
	^ maxLength
]

{ #category : 'accessing' }
AgentScriptEvaluator >> maxLength: anInteger [
	"Cut a printString longer than anInteger characters"
	maxLength := anInteger
]

{ #category : 'private' }
AgentScriptEvaluator >> resultFor: anObject [
	"An AgentResult is the answer itself; anything else is answered as its printString, cut at maxLength"
	| printed |
	(anObject isKindOf: AgentResult) ifTrue: [ ^ anObject ].
	printed := anObject printString.
	^ AgentResult text: (printed size > maxLength
		ifTrue: [ (printed first: maxLength) , '... (truncated, ' , (printed size - maxLength) asString , ' more chars)' ]
		ifFalse: [ printed ])
]

{ #category : 'private' }
AgentScriptEvaluator >> signalTimeoutAgainFor: aBlock in: aProcess [
	"valueWithin:onTimeout: signals TimedOut once, and a script that catches Exception can swallow it. Answer a process that signals it again every 100 ms from shortly after the timeout, until it is terminated. It runs at the priority of valueWithin:onTimeout:'s own watchdog, and its signal carries the tag that one's handler looks for: the block"
	^ [ (Delay forMilliseconds: timeout asMilliSeconds + 100) wait.
	[ aProcess signalException: (TimedOut new tag: aBlock).
	(Delay forMilliseconds: 100) wait ] repeat ]
		forkAt: Processor timingPriority - 1
		named: 'AgentScriptEvaluator timeout'
]

{ #category : 'accessing' }
AgentScriptEvaluator >> timeout [
	"The Duration after which a running script is stopped"
	^ timeout
]

{ #category : 'accessing' }
AgentScriptEvaluator >> timeout: aDuration [
	"Stop a script that is still running after aDuration"
	timeout := aDuration
]

{ #category : 'private' }
AgentScriptEvaluator >> timeoutResult [
	^ AgentResult error: 'Timeout: the script was stopped after ' , timeout asMilliSeconds printString , ' ms. Send a smaller script, or ask for less (a limit, a smaller depth).'
]

{ #category : 'private' }
AgentScriptEvaluator >> undeclaredClassNameIn: aCodeError [
	"The capitalised name the compiler did not know, or nil when the error is of another kind or the name cannot be told"
	| node name |
	((aCodeError messageText ifNil: [ '' ]) includesSubstring: 'Undeclared') ifFalse: [ ^ nil ].
	node := [ aCodeError node ] on: Error do: [ :error | error return: nil ].
	name := [ node name asString ] on: Error do: [ :error | error return: nil ].
	^ (name notNil and: [ name notEmpty and: [ name first isUppercase ] ]) ifTrue: [ name ]
]

{ #category : 'private' }
AgentScriptEvaluator >> valueOf: aString [
	"Compile aString as a script and answer its last value"
	^ Smalltalk compiler evaluate: aString
]
