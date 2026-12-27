"
Evaluates one Smalltalk script for an agent and answers an `AgentResult`. It is the logic behind the MCP `evaluate` tool, in a class that examples can exercise.

- `AgentScriptEvaluator new evaluate: aString` compiles and runs the script and answers the printString of its last value as an `AgentResult`. A script whose last value is already an `AgentResult` (what every `AgentApi` selector answers) gets that result back as it is.
- `maxLength:` cuts a longer printString and says how many characters are missing. Whatever it is set to, no answer is longer than `AgentResult maxTextSize`.
- An `Error` in the script comes back as an error `AgentResult`.
- `timeout:` takes a `Duration`. A script still running after it is stopped and answered as an error, and the next script runs as if nothing had happened. `AgentScriptEvaluator defaultTimeout` is twenty minutes, because the callers that exist today run whole test suites through the `evaluate` tool and wait that long; an agent should ask for much less.

## What the timeout cannot stop

The timeout is `valueWithin:onTimeout:`: a watchdog process, at priority 79, signals `TimedOut` in the process that runs the script. That stops Smalltalk code, a tight loop such as `[ true ] whileTrue` and a wait on a `Semaphore` or a `Delay` included. Three things it cannot stop:

- **A blocking primitive or FFI call cannot be stopped.** While the VM is inside one (`LibC system: 'sleep 600'`, a blocking read on a socket or a pipe opened without a timeout), no Smalltalk process runs, the watchdog included. The whole image waits until the call returns. Give such calls their own limit, or do not make them.
- A script that raises its own priority to 79 or more is never pre-empted by the watchdog.
- `TimedOut` is a `Notification`. A script that catches `Exception` around every step of a loop (`[ ... ] on: Exception do: [ ... ]` inside `whileTrue`) can swallow it and keep going. Catch `Error`, not `Exception`.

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

{ #category : 'evaluating' }
AgentScriptEvaluator >> evaluate: aString [
	"Run the script and answer an AgentResult: its last value, what went wrong, or that it was stopped at the timeout"
	^ [ self evaluateWithoutTimeout: aString ]
		valueWithin: timeout
		onTimeout: [ self timeoutResult ]
]

{ #category : 'private' }
AgentScriptEvaluator >> evaluateWithoutTimeout: aString [
	"Printing the value is inside the handler too: a printOn: that fails is the script's failure"
	^ [ self resultFor: (self valueOf: aString) ]
		on: Error
		do: [ :error | error return: (AgentResult error: 'Error: ' , error class name , ' - ' , error messageText asString) ]
]

{ #category : 'initialization' }
AgentScriptEvaluator >> initialize [
	super initialize.
	maxLength := AgentResult maxTextSize.
	timeout := self class defaultTimeout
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
