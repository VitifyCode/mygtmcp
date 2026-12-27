"
What to look at when a message was not understood: the selectors the receiver's class does understand that are close to the one sent, and the classes that implement the selector sent.

- `closeTo: aSelector in: aClass` answers at most three selectors, the closest first, then in alphabetical order. Close means an edit distance (letters added, removed or replaced) of at most a third of the selector's size, so `totalAera` finds `totalArea`.
- `classesImplementing: aSelector` answers at most three class names, the classes of our own code first (see `AgentErrorFrameFilter>>isProjectMethod:`), then in alphabetical order.
"
Class {
	#name : 'AgentErrorSelectorHints',
	#superclass : 'Object',
	#instVars : [
		'filter'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'accessing' }
AgentErrorSelectorHints class >> maxHints [
	"How many selectors, and how many classes, are answered at most"
	^ 3
]

{ #category : 'looking up' }
AgentErrorSelectorHints >> classesImplementing: aSelector [
	"Names of the classes that implement aSelector: ours first, then alphabetical, maxHints at most"
	| ours others |
	ours := SortedCollection new.
	others := SortedCollection new.
	(SystemNavigation default allImplementorsOf: aSelector asSymbol) do: [ :each |
		((self filter isProjectMethod: each) ifTrue: [ ours ] ifFalse: [ others ])
			add: each methodClass name asString ].
	^ (ours asArray , others asArray) first: (ours size + others size min: self class maxHints)
]

{ #category : 'looking up' }
AgentErrorSelectorHints >> closeTo: aSelector in: aClass [
	"The selectors aClass understands that are close to aSelector: closest first, then alphabetical, maxHints at most"
	| sent limit scored |
	sent := aSelector asString.
	limit := sent size // 3 max: 1.
	scored := OrderedCollection new.
	aClass allSelectors do: [ :each | | candidate distance |
		candidate := each asString.
		(candidate size - sent size) abs <= limit ifTrue: [
			distance := self distanceFrom: sent to: candidate.
			(distance > 0 and: [ distance <= limit ]) ifTrue: [ scored add: distance -> candidate ] ] ].
	scored := scored asSortedCollection: [ :a :b |
		a key < b key or: [ a key = b key and: [ a value <= b value ] ] ].
	^ (scored asArray first: (scored size min: self class maxHints)) collect: [ :each | each value ]
]

{ #category : 'private' }
AgentErrorSelectorHints >> distanceFrom: aString to: anotherString [
	"The edit distance of Levenshtein: how many letters to add, remove or replace to turn one into the other"
	| previous current |
	previous := (0 to: anotherString size) asArray.
	aString doWithIndex: [ :character :i |
		current := Array new: anotherString size + 1.
		current at: 1 put: i.
		anotherString doWithIndex: [ :other :j |
			current at: j + 1 put: (((previous at: j + 1) + 1 min: (current at: j) + 1)
				min: (previous at: j) + (character = other ifTrue: [ 0 ] ifFalse: [ 1 ])) ].
		previous := current ].
	^ previous last
]

{ #category : 'accessing' }
AgentErrorSelectorHints >> filter [
	^ filter ifNil: [ filter := AgentErrorFrameFilter new ]
]

{ #category : 'accessing' }
AgentErrorSelectorHints >> filter: anAgentErrorFrameFilter [
	"The filter that says which classes are ours; pass one that is already in use to save its computation"
	filter := anAgentErrorFrameFilter
]
