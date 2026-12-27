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
				nextPutAll: (lines at: line) ] ]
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
	maxLength := AgentResult maxTextSize.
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
AgentScriptEvaluator >> valueOf: aString [
	"Compile aString as a script and answer its last value"
	^ Smalltalk compiler evaluate: aString
]
