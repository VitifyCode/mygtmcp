"
The baseline of `AgentApi >> diffSinceBaseline`: a snapshot of which methods every class and trait of the image had at one moment, and the list of what differs now.

What is listed, as sorted lines:
- `added Class>>selector`, `changed Class>>selector`, `removed Class>>selector`; the class side reads `Class class>>selector`.
- `added class Name (3 methods)` and `removed class Name (3 methods)`: a whole class is one line, not one line per method.

A method is changed when its source differs; compiling the same source again is not a change. A class that was added and removed again leaves nothing. Not listed: a method that only moved to another protocol, a class whose definition changed (its variables, its superclass), and methods a class gets from a trait (the change shows on the trait).

Which baseline:
- `AgentChangeBaseline current` is the shared one, the start of the agent's run. It is taken by `AgentChangeBaseline reset`, which whoever starts a run should send, or else the first time it is needed: just before the first `AgentApi >> compile:in:category:`, so everything compiled through `AgentApi` is in the diff.
- `AgentChangeBaseline new` is a snapshot of now, for whoever wants to keep one.
- `AgentChangeBaseline withFreshDo:` is for examples: a fresh shared baseline during the block, the previous one back afterwards, so running the examples never moves the baseline of a run.

Why a snapshot and not Iceberg's diff to the reference commit: it works whether or not a repository is registered, it sees every package including ones no repository knows, and it has none of the differences a load can leave behind. It costs about a third of a second to take in a full GT image (some 70,000 classes and class sides, 470,000 methods) and about as much to compare. It keeps the replaced methods and the removed classes alive for as long as it lives.
"
Class {
	#name : 'AgentChangeBaseline',
	#superclass : 'Object',
	#instVars : [
		'snapshot'
	],
	#classInstVars : [
		'current'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'accessing' }
AgentChangeBaseline class >> current [
	"The shared baseline, taken now if there is none yet"
	^ current ifNil: [ current := self new ]
]

{ #category : 'testing' }
AgentChangeBaseline class >> hasCurrent [
	"Whether a shared baseline has been taken"
	^ current notNil
]

{ #category : 'accessing' }
AgentChangeBaseline class >> reset [
	"Take a new shared baseline now: send this when a run starts"
	^ current := self new
]

{ #category : 'accessing' }
AgentChangeBaseline class >> withFreshDo: aBlock [
	"Evaluate aBlock with a baseline taken now as the shared one, and put the previous one back afterwards"
	| previous |
	previous := current.
	current := self new.
	^ [ aBlock cull: current ] ensure: [ current := previous ]
]

{ #category : 'private' }
AgentChangeBaseline >> addChangesOf: aBehavior since: aMethodDictionary to: aCollection [
	| now new |
	now := aBehavior methodDict.
	new := 0.
	now keysAndValuesDo: [ :selector :method |
		(aMethodDictionary at: selector ifAbsent: [ nil ])
			ifNil: [
				new := new + 1.
				method isFromTrait
					ifFalse: [ aCollection add: 'added ', aBehavior name, '>>', selector ] ]
			ifNotNil: [ :before |
				(before ~~ method and: [ method isFromTrait not and: [ before sourceCode ~= method sourceCode ] ])
					ifTrue: [ aCollection add: 'changed ', aBehavior name, '>>', selector ] ] ].
	aMethodDictionary size + new = now size ifTrue: [ ^ self ].
	aMethodDictionary keysDo: [ :selector |
		(now includesKey: selector)
			ifFalse: [ aCollection add: 'removed ', aBehavior name, '>>', selector ] ]
]

{ #category : 'converting' }
AgentChangeBaseline >> asAgentResult [
	"The diff as an answer; never an error"
	^ AgentResult text: self asAgentText
]

{ #category : 'converting' }
AgentChangeBaseline >> asAgentText [
	"One line when nothing changed; otherwise the counts, then the change lines"
	| lines |
	lines := self changeLines.
	lines isEmpty ifTrue: [ ^ 'no changes since baseline' ].
	^ String streamContents: [ :stream |
		stream
			print: lines size;
			nextPutAll: (lines size = 1 ifTrue: [ ' change' ] ifFalse: [ ' changes' ]);
			nextPutAll: ' since baseline: ';
			print: (lines count: [ :each | each beginsWith: 'added ' ]);
			nextPutAll: ' added, ';
			print: (lines count: [ :each | each beginsWith: 'changed ' ]);
			nextPutAll: ' changed, ';
			print: (lines count: [ :each | each beginsWith: 'removed ' ]);
			nextPutAll: ' removed'.
		lines do: [ :each | stream lf; nextPutAll: each ] ]
]

{ #category : 'accessing' }
AgentChangeBaseline >> changeLines [
	"What differs now from the snapshot, one sorted line for each method or whole class added, changed or removed"
	| lines seen |
	lines := OrderedCollection new.
	seen := IdentitySet new.
	Smalltalk globals allBehaviorsDo: [ :each |
		seen add: each.
		snapshot
			at: each
			ifPresent: [ :before | self addChangesOf: each since: before value to: lines ]
			ifAbsent: [
				each isMeta ifFalse: [
					lines add: 'added class ', each name, ' ',
						(self methodsText: each methodDict size + each classSide methodDict size) ] ] ].
	snapshot keysAndValuesDo: [ :behavior :before |
		((seen includes: behavior) or: [ behavior isMeta ]) ifFalse: [
			lines add: 'removed class ', before key, ' ',
				(self methodsText: before value size
					+ (snapshot at: behavior classSide ifPresent: [ :classSide | classSide value size ] ifAbsent: [ 0 ])) ] ].
	^ AgentResult sortedLines: lines
]

{ #category : 'initialization' }
AgentChangeBaseline >> initialize [
	super initialize.
	self take
]

{ #category : 'private' }
AgentChangeBaseline >> methodsText: anInteger [
	^ '(', anInteger printString, (anInteger = 1 ifTrue: [ ' method)' ] ifFalse: [ ' methods)' ])
]

{ #category : 'private' }
AgentChangeBaseline >> take [
	"Remember, for every class, trait and class side, its name and a copy of its method dictionary"
	snapshot := IdentityDictionary new.
	Smalltalk globals allBehaviorsDo: [ :each |
		snapshot at: each put: each name -> each methodDict copy ]
]
