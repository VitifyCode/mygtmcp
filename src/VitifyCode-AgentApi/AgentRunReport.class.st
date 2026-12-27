"
The answer of `AgentApi >> runExamplesIn:`: several gtExamples run one after the other, in the order of their `Class>>selector` names.

`asAgentText` is short on purpose. The first line is the counts, `3 examples in Name: 1 green, 1 red, 1 error`. Then come only the examples that did not pass, each as `AgentRunOutcome` writes it; green examples are counted and not listed. `asAgentResult` is an error answer as soon as one example is red or erroring.
"
Class {
	#name : 'AgentRunReport',
	#superclass : 'Object',
	#instVars : [
		'title',
		'outcomes'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentRunReport class >> of: aCollectionOfGtExamples titled: aString [
	"Run the examples, sorted by name, and answer the report; aString names what was run"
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
			nextPutAll: (outcomes size = 1 ifTrue: [ ' example in ' ] ifFalse: [ ' examples in ' ]);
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
			thenDo: [ :each | stream lf; nextPutAll: each asAgentText ] ]
]

{ #category : 'testing' }
AgentRunReport >> isAllGreen [
	^ outcomes allSatisfy: [ :each | each isPass ]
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
		a methodClass name < b methodClass name
			or: [ a methodClass name = b methodClass name and: [ a selector <= b selector ] ] ].
	outcomes := sorted collect: [ :each | AgentRunOutcome of: each ]
]

{ #category : 'private' }
AgentRunReport >> setTitle: aString [
	title := aString
]
