"
Turns an exception or a failed example into a short text an agent can act on: what failed, where in our code, and what to look at.

- `AgentErrorSummary fromException: anException` must be sent while the exception is being handled (inside the `on:do:` block): everything is read from the exception at that moment and kept as strings, so the summary holds no context, no receiver and nothing of the UI.
- `errorClassName`, `messageText` and `receiverText` say what failed. The receiver's printString is cut to `receiverTextLimit` characters, on one line.
- `frames` says where in our code: the project frames the error went through, innermost first, `maxFrames` at most. System frames are counted (`systemFrameCount`, `removedFrameCount`), not shown. `AgentErrorFrameFilter` reads the stack and defines what a project frame is.
- For a message not understood, `closeSelectors` and `implementorsElsewhere` say what to look at: the selectors the receiver does understand that are close to `missingSelector`, and the classes that implement it (`AgentErrorSelectorHints`).
- `AgentErrorSummary fromExampleResult: aResult` takes the result of `anExample run`. `exampleName` names the example, `causeLine` says in one line why it is red (`expected` and `actual` for a failed `assert:equals:`), and the rest is read from the exception the result kept.
- `asAgentText` is what the agent reads, eleven lines at most: the cause line of an example, the error class and message, the receiver, the frames, how many frames are not shown, then the suggestions. Nothing of the moment is in it (no address, hash, time or process), so the same error gives the same text; a receiver whose own printString changes from run to run is the one exception.
"
Class {
	#name : 'AgentErrorSummary',
	#superclass : 'Object',
	#instVars : [
		'errorClassName',
		'messageText',
		'receiverText',
		'frames',
		'systemFrameCount',
		'removedFrameCount',
		'missingSelector',
		'closeSelectors',
		'implementorsElsewhere',
		'exampleName',
		'outcome',
		'expected',
		'actual'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentErrorSummary class >> fromExampleResult: anExampleResult [
	"For the result of running a gtExample (`anExample run`): green, red or erroring"
	^ self new setExampleResult: anExampleResult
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

{ #category : 'accessing' }
AgentErrorSummary >> actual [
	"For a failed equality assertion: the printString of what came. Nil otherwise."
	^ actual
]

{ #category : 'converting' }
AgentErrorSummary >> asAgentText [
	"The summary as text for an agent, eleven lines at most: the cause line of an example, the error class and message, the receiver, our frames, how many frames are not shown, then what to look at. The same error gives the same text."
	| lines |
	lines := OrderedCollection new.
	self causeLine ifNotNil: [ :line | lines add: line ].
	errorClassName isEmpty ifTrue: [ ^ String lf join: lines ].
	outcome = #error ifFalse: [
		lines add: (messageText isEmpty
			ifTrue: [ errorClassName ]
			ifFalse: [ errorClassName , ': ' , messageText ]) ].
	receiverText isEmpty ifFalse: [ lines add: 'receiver: ' , receiverText ].
	frames isEmpty
		ifTrue: [ lines add: 'frames: none in our code' ]
		ifFalse: [
			lines add: 'frames, innermost first:'.
			frames do: [ :each | lines add: '  ' , each ] ].
	removedFrameCount > 0 ifTrue: [ lines add: self notShownLine ].
	closeSelectors isEmpty ifFalse: [ lines add: 'did you mean: ' , (', ' join: closeSelectors) ].
	implementorsElsewhere isEmpty ifFalse: [
		lines add: '#' , missingSelector , ' is implemented in: ' , (', ' join: implementorsElsewhere) ].
	^ String lf join: lines
]

{ #category : 'accessing' }
AgentErrorSummary >> causeLine [
	"For an example result, one line: which example, and why it is red. Nil for a summary built from an exception."
	exampleName ifNil: [ ^ nil ].
	outcome = #passed ifTrue: [ ^ exampleName , ' passed' ].
	outcome = #failed ifTrue: [
		^ exampleName , ' failed: ' , (expected
			ifNil: [ messageText ]
			ifNotNil: [ 'expected ' , expected , ', got ' , actual ]) ].
	^ exampleName , ' raised ' , errorClassName , (messageText isEmpty
		ifTrue: [ '' ]
		ifFalse: [ ': ' , messageText ])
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
AgentErrorSummary >> exampleName [
	"For an example result: the example as 'Class>>selector'. Nil for a summary built from an exception."
	^ exampleName
]

{ #category : 'accessing' }
AgentErrorSummary >> expected [
	"For a failed equality assertion: the printString of what was expected. Nil otherwise."
	^ expected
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
AgentErrorSummary >> notShownLine [
	| ours |
	ours := removedFrameCount - systemFrameCount.
	^ 'frames not shown: ' , systemFrameCount printString , ' system' , (ours > 0
		ifTrue: [ ', ' , ours printString , ' of ours' ]
		ifFalse: [ '' ])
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
AgentErrorSummary >> setExampleResult: anExampleResult [
	| exception |
	exampleName := (AgentErrorFrameFilter new nameOfClass: anExampleResult example methodClass)
		, '>>' , anExampleResult example selector.
	anExampleResult isSuccess ifTrue: [ outcome := #passed. ^ self ].
	outcome := anExampleResult isFailure ifTrue: [ #failed ] ifFalse: [ #error ].
	exception := anExampleResult returnValueOrExampleException.
	(exception isKindOf: Exception) ifFalse: [ ^ self ].
	self setException: exception lastMethod: ([ anExampleResult example method ] on: Error do: [ :error | nil ]).
	"After the run only a message not understood still knows its receiver"
	(exception isKindOf: MessageNotUnderstood) ifFalse: [ receiverText := '' ].
	outcome = #failed ifTrue: [
		self setExpectedAndActualFrom: (exception messageText ifNil: [ '' ]) asString ]
]

{ #category : 'private' }
AgentErrorSummary >> setException: anException [
	self setException: anException lastMethod: nil
]

{ #category : 'private' }
AgentErrorSummary >> setException: anException lastMethod: aCompiledMethodOrNil [
	| filter |
	errorClassName := anException class name asString.
	messageText := self oneLine: (anException messageText ifNil: [ '' ]) asString upTo: 200.
	receiverText := self
		oneLine: (self printStringOf: ([ anException receiver ] on: Error do: [ :error | nil ]))
		upTo: self class receiverTextLimit.
	filter := AgentErrorFrameFilter new
		maxFrames: self class maxFrames;
		lastMethod: aCompiledMethodOrNil;
		yourself.
	self setFramesFrom: ([ anException signalerContext ] on: Error do: [ :error | nil ]) filter: filter.
	(anException isKindOf: MessageNotUnderstood) ifTrue: [
		[ self setHintsFor: anException message selector receiver: anException receiver filter: filter ]
			on: Error
			do: [ :error | "no hint is better than a second error" ] ]
]

{ #category : 'private' }
AgentErrorSummary >> setExpectedAndActualFrom: aString [
	"assert:equals: says 'Got <actual> instead of <expected>.', in GT's Object and in SUnit's TestAsserter alike"
	| got instead end |
	got := aString findString: 'Got '.
	got = 0 ifTrue: [ ^ self ].
	instead := aString findString: ' instead of ' startingAt: got.
	instead = 0 ifTrue: [ ^ self ].
	end := aString last = $. ifTrue: [ aString size - 1 ] ifFalse: [ aString size ].
	actual := self oneLine: (aString copyFrom: got + 4 to: instead - 1) upTo: self class receiverTextLimit.
	expected := self oneLine: (aString copyFrom: instead + 12 to: end) upTo: self class receiverTextLimit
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

{ #category : 'accessing' }
AgentErrorSummary >> systemFrameCount [
	"Frames of the stack that are not our own code: Pharo and GT"
	^ systemFrameCount
]
