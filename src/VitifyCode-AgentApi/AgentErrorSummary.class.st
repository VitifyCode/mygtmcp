"
Turns an exception or a failed example into a short text an agent can act on: what failed, where in our code, and what to look at.

- `AgentErrorSummary fromException: anException` must be sent while the exception is being handled (inside the `on:do:` block): everything is read from the exception at that moment and kept as strings, so the summary holds no context, no receiver and nothing of the UI.
- `errorClassName`, `messageText` and `receiverText` say what failed. The receiver's printString is cut to `receiverTextLimit` characters, on one line.
- `frames` says where in our code: the project frames the error went through, innermost first, `maxFrames` at most. System frames are counted (`systemFrameCount`, `removedFrameCount`), not shown. `AgentErrorFrameFilter` reads the stack and defines what a project frame is.
- For a message not understood, `closeSelectors` and `implementorsElsewhere` say what to look at: the selectors the receiver does understand that are close to `missingSelector`, and the classes that implement it (`AgentErrorSelectorHints`).
- `fromExampleResult:` and `asAgentText` are still the contract shell.
"
Class {
	#name : 'AgentErrorSummary',
	#superclass : 'Object',
	#instVars : [
		'source',
		'errorClassName',
		'messageText',
		'receiverText',
		'frames',
		'systemFrameCount',
		'removedFrameCount',
		'missingSelector',
		'closeSelectors',
		'implementorsElsewhere'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentErrorSummary class >> fromExampleResult: anExampleResult [
	^ self new setSource: anExampleResult
]

{ #category : 'instance creation' }
AgentErrorSummary class >> fromException: anException [
	"Send this inside the handler block: the stack is gone once the handler returns"
	^ self new setException: anException
]

{ #category : 'accessing' }
AgentErrorSummary class >> maxFrames [
	"Project frames kept, the nearest to the error"
	^ 5
]

{ #category : 'accessing' }
AgentErrorSummary class >> receiverTextLimit [
	"Characters kept of the receiver's printString"
	^ 80
]

{ #category : 'converting' }
AgentErrorSummary >> asAgentText [
	^ (AgentResult notImplemented: #asAgentText) text
]

{ #category : 'accessing' }
AgentErrorSummary >> closeSelectors [
	"For a message not understood: the selectors the receiver understands that are close to the one sent, closest first, three at most. Empty for other errors."
	^ closeSelectors
]

{ #category : 'accessing' }
AgentErrorSummary >> errorClassName [
	"The name of the exception's class, for example 'ZeroDivide'"
	^ errorClassName
]

{ #category : 'accessing' }
AgentErrorSummary >> frames [
	"The frames of our own code the error went through, innermost first, maxFrames at most, as 'Class>>selector' or '[] in Class>>selector'. See AgentErrorFrameFilter>>isProjectMethod: for what our own code is."
	^ frames
]

{ #category : 'accessing' }
AgentErrorSummary >> implementorsElsewhere [
	"For a message not understood: names of the classes that implement the selector sent, ours first, three at most. Empty for other errors."
	^ implementorsElsewhere
]

{ #category : 'initialization' }
AgentErrorSummary >> initialize [
	super initialize.
	errorClassName := ''.
	messageText := ''.
	receiverText := ''.
	frames := #().
	systemFrameCount := 0.
	removedFrameCount := 0.
	closeSelectors := #().
	implementorsElsewhere := #()
]

{ #category : 'accessing' }
AgentErrorSummary >> messageText [
	"The exception's own message on one line, empty when it has none"
	^ messageText
]

{ #category : 'accessing' }
AgentErrorSummary >> missingSelector [
	"For a message not understood: the selector sent. Nil for other errors."
	^ missingSelector
]

{ #category : 'private' }
AgentErrorSummary >> oneLine: aString upTo: anInteger [
	"aString with every run of separators as one space, cut to anInteger characters ending with '...'"
	| line |
	line := (aString substrings: Character separators) inject: '' into: [ :all :each |
		all isEmpty ifTrue: [ each ] ifFalse: [ all , ' ' , each ] ].
	^ line size <= anInteger
		ifTrue: [ line ]
		ifFalse: [ (line first: anInteger - 3) , '...' ]
]

{ #category : 'private' }
AgentErrorSummary >> printStringOf: anObject [
	"A printOn: that fails must not hide the error being summarised"
	^ [ anObject printString ]
		on: Error
		do: [ :error | 'an instance of ' , anObject class name , ' (its printString fails)' ]
]

{ #category : 'accessing' }
AgentErrorSummary >> receiverText [
	"The printString of the object the failing message was sent to, on one line, at most receiverTextLimit characters"
	^ receiverText
]

{ #category : 'accessing' }
AgentErrorSummary >> removedFrameCount [
	"Frames of the stack that are not in frames: the system frames, and the project frames beyond maxFrames"
	^ removedFrameCount
]

{ #category : 'private' }
AgentErrorSummary >> setException: anException [
	| filter |
	errorClassName := anException class name asString.
	messageText := self oneLine: (anException messageText ifNil: [ '' ]) asString upTo: 200.
	receiverText := self
		oneLine: (self printStringOf: ([ anException receiver ] on: Error do: [ :error | nil ]))
		upTo: self class receiverTextLimit.
	filter := AgentErrorFrameFilter new maxFrames: self class maxFrames; yourself.
	self setFramesFrom: ([ anException signalerContext ] on: Error do: [ :error | nil ]) filter: filter.
	(anException isKindOf: MessageNotUnderstood) ifTrue: [
		[ self setHintsFor: anException message selector receiver: anException receiver filter: filter ]
			on: Error
			do: [ :error | "no hint is better than a second error" ] ]
]

{ #category : 'private' }
AgentErrorSummary >> setFramesFrom: aContext filter: aFilter [
	aFilter readFrom: aContext.
	frames := aFilter frames.
	systemFrameCount := aFilter systemFrameCount.
	removedFrameCount := aFilter systemFrameCount + aFilter omittedProjectFrameCount
]

{ #category : 'private' }
AgentErrorSummary >> setHintsFor: aSelector receiver: anObject filter: aFilter [
	| hints |
	hints := AgentErrorSelectorHints new filter: aFilter; yourself.
	missingSelector := aSelector asString.
	closeSelectors := hints closeTo: aSelector in: anObject class.
	implementorsElsewhere := hints classesImplementing: aSelector
]

{ #category : 'private' }
AgentErrorSummary >> setSource: anObject [
	source := anObject
]

{ #category : 'accessing' }
AgentErrorSummary >> systemFrameCount [
	"Frames of the stack that are not our own code: Pharo and GT"
	^ systemFrameCount
]
