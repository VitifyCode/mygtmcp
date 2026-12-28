"
The answer of `AgentApi >> runExamplesIn:`: several gtExamples run one after the other, in the order of their `Class>>selector` names.

`asAgentText` is short on purpose. The first line is the counts, `3 examples in Name: 1 green, 1 red, 1 error`. Then come only the examples that did not pass, each as `AgentRunOutcome` writes it; green examples are counted and not listed. `asAgentResult` is an error answer as soon as one example is red or erroring.
"
Class {
	#name : 'AgentRunReport',
	#superclass : 'Object',
	#instVars : [
		'title',
		'outcomes',
		'durations',
		'slowThreshold'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentRunReport class >> of: aCollectionOfGtExamples titled: aString [
	"Run the examples and the TestCase instances, sorted by name, and answer the report; aString names what was run"
	^ self new setTitle: aString; run: aCollectionOfGtExamples; yourself
]

{ #category : 'converting' }
AgentRunReport >> asAgentResult [
	"A text answer when every example passed, an error answer otherwise"
	^ self isAllGreen
		ifTrue: [ AgentResult text: self asAgentText ]
		ifFalse: [ AgentResult error: self asAgentText ]
]

{ #category : 'converting' }
AgentRunReport >> asAgentText [
	"The counts, then one entry for each example that did not pass"
	^ String streamContents: [ :stream |
		stream
			print: outcomes size;
			space;
			nextPutAll: self noun;
			nextPutAll: ' in ';
			nextPutAll: title;
			nextPutAll: ': ';
			print: (outcomes count: [ :each | each isPass ]);
			nextPutAll: ' green, ';
			print: (outcomes count: [ :each | each isFail ]);
			nextPutAll: ' red, ';
			print: (outcomes count: [ :each | each isError ]);
			nextPutAll: ' error'.
		outcomes
			reject: [ :each | each isPass ]
			thenDo: [ :each | stream lf; nextPutAll: each asAgentText ].
		self isSlow ifTrue: [ stream lf; nextPutAll: self slowText ] ]
]

{ #category : 'private' }
AgentRunReport >> classNameOf: aGtExampleOrTestCase [
	^ (aGtExampleOrTestCase isKindOf: TestCase)
		ifTrue: [ aGtExampleOrTestCase class name ]
		ifFalse: [ aGtExampleOrTestCase methodClass name ]
]

{ #category : 'testing' }
AgentRunReport >> isAllGreen [
	^ outcomes allSatisfy: [ :each | each isPass ]
]

{ #category : 'testing' }
AgentRunReport >> isSlow [
	"Whether the run took longer than the threshold, so that the answer should say where the time went"
	^ (durations inject: 0 into: [ :sum :each | sum + each value ]) > self slowThreshold asMilliSeconds
]

{ #category : 'private' }
AgentRunReport >> noun [
	"What was run, for the first line: examples, tests, or both"
	| tests |
	tests := outcomes count: [ :each | each isTest ].
	tests = 0 ifTrue: [ ^ outcomes size = 1 ifTrue: [ 'example' ] ifFalse: [ 'examples' ] ].
	tests = outcomes size ifTrue: [ ^ outcomes size = 1 ifTrue: [ 'test' ] ifFalse: [ 'tests' ] ].
	^ 'examples and tests'
]

{ #category : 'accessing' }
AgentRunReport >> outcomes [
	"One AgentRunOutcome for each example, sorted by name"
	^ outcomes
]

{ #category : 'private' }
AgentRunReport >> run: aCollectionOfGtExamples [
	| sorted |
	sorted := aCollectionOfGtExamples asArray sorted: [ :a :b |
		| first second |
		first := self classNameOf: a.
		second := self classNameOf: b.
		first < second or: [ first = second and: [ a selector <= b selector ] ] ].
	durations := OrderedCollection new.
	outcomes := sorted collect: [ :each |
		| outcome |
		durations add: (self classNameOf: each) -> [ outcome := AgentRunOutcome of: each ] timeToRun asMilliSeconds.
		outcome ]
]

{ #category : 'private' }
AgentRunReport >> seconds: milliseconds [
	"Milliseconds as seconds with one decimal"
	^ (milliseconds / 1000) asFloat printShowingDecimalPlaces: 1
]

{ #category : 'private' }
AgentRunReport >> setTitle: aString [
	title := aString
]

{ #category : 'accessing' }
AgentRunReport >> slowText [
	"How long the run took and the three classes that took longest, on one line"
	| byClass slowest |
	byClass := Dictionary new.
	durations do: [ :each | byClass at: each key put: (byClass at: each key ifAbsent: [ 0 ]) + each value ].
	slowest := byClass associations sorted: [ :a :b | a value > b value or: [ a value = b value and: [ a key <= b key ] ] ].
	^ String streamContents: [ :stream |
		stream
			nextPutAll: 'took ';
			nextPutAll: (self seconds: (byClass inject: 0 into: [ :sum :each | sum + each ]));
			nextPutAll: ' s; slowest: '.
		(slowest first: (3 min: slowest size))
			do: [ :each | stream nextPutAll: each key; space; nextPutAll: (self seconds: each value); nextPutAll: ' s' ]
			separatedBy: [ stream nextPutAll: ', ' ].
		stream nextPutAll: '. Name fewer classes or packages to wait less.' ]
]

{ #category : 'accessing' }
AgentRunReport >> slowThreshold [
	"A run longer than this says where the time went; five seconds unless set"
	^ slowThreshold ifNil: [ 5 seconds ]
]

{ #category : 'accessing' }
AgentRunReport >> slowThreshold: aDuration [
	slowThreshold := aDuration
]
