"
The one object an agent's script talks to: ten selectors, each answering an `AgentResult`.

Looking up: `sendersOf:limit:`, `implementorsOf:`, `referencesTo:`, `examplesFor:`, `classSummaryOf:`, `contextFor:depth:`.
Changing and running: `compile:in:category:`, `runExample:in:`, `runExamplesIn:`, `diffSinceBaseline`.

The lookups are done by `AgentLookup`; running examples answers through `AgentRunOutcome` and `AgentRunReport`; the diff comes from `AgentChangeBaseline`; a compile also rewrites the class's Tonel file through `AgentTonelExport`. A script reaches this object through the MCP `evaluate` tool (`AgentScriptEvaluator`); `docs/AGENT-API.md` is the guide for agents.

The protocol is fixed. To add a selector or change what one takes, change `AgentApiExamples>>apiHasTenSelectors` first, on its own.

Class and selector arguments are symbols or strings. Helper methods that are not part of the protocol start with `private`.
"
Class {
	#name : 'AgentApi',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'looking up' }
AgentApi >> classSummaryOf: aClassName [
	"One compact block for the class: superclass, package, comment, variables, subclasses, and the methods of each side with their line counts. A class too big for one answer lists method names only and says so. An unknown class answers the close class names."
	^ AgentLookup new classSummaryResultOf: aClassName
]

{ #category : 'changing and running' }
AgentApi >> compile: aSourceString in: aClassName category: aCategoryName [
	"Compile a method into a class ('Name class' for the class side) and say whether it is new or replaced one. A nil or empty category keeps the method's protocol. A syntax error or an undeclared variable is the answer, with its line, and nothing is installed. The first compile takes the baseline of diffSinceBaseline if none was taken."
	| class known category |
	class := self privateBehaviorNamed: aClassName.
	class ifNil: [ ^ AgentResult error: 'unknown class: ', aClassName asString ].
	AgentChangeBaseline current.
	known := class selectors.
	category := (aCategoryName isNil or: [ aCategoryName isEmpty ]) ifFalse: [ aCategoryName asString ].
	^ [ | selector |
		selector := class compile: aSourceString asString classified: category.
		AgentTonelExport new exportMethod: class >> selector.
		AgentResult text: ((known includes: selector) ifTrue: [ 'replaced ' ] ifFalse: [ 'compiled ' ]),
			class name, '>>', selector, ' (', (class >> selector) protocolName, ')' ]
		on: Error, OCUndeclaredVariableWarning
		do: [ :problem | problem return: (self privateCompileProblem: problem in: class source: aSourceString asString) ]
]

{ #category : 'looking up' }
AgentApi >> contextFor: aClassName depth: anInteger [
	"The context pack of the class in one answer: its summary and source, who refers to it, who sends its selectors, its examples and its collaborators. Depth 1 names the collaborators, depth 2 adds their summaries, depth 3 those of their collaborators. A pack too big for one answer is shortened, far collaborators and method source first, and ends with what was cut (AgentLookupPack)."
	^ AgentLookup new contextResultFor: aClassName depth: anInteger
]

{ #category : 'changing and running' }
AgentApi >> diffSinceBaseline [
	"List the methods added, changed and removed, and the classes added and removed, since the baseline, sorted, counts first. The baseline is the shared AgentChangeBaseline: a snapshot of the image's methods taken by `AgentChangeBaseline reset` when a run starts or, failing that, just before the first compile:in:category:. A snapshot and not Iceberg's diff, so the answer does not depend on a registered repository or on what a load left modified."
	AgentChangeBaseline hasCurrent ifFalse: [
		AgentChangeBaseline current.
		^ AgentResult text: 'no changes since baseline (taken now)' ].
	^ AgentChangeBaseline current asAgentResult
]

{ #category : 'looking up' }
AgentApi >> examplesFor: aClassName [
	"The gtExamples that refer to the class, one Class>>selector line each under a header with the count, project packages first. A class without any says so."
	^ AgentLookup new examplesResultOf: aClassName
]

{ #category : 'looking up' }
AgentApi >> implementorsOf: aSelector [
	"The methods named aSelector, one Class>>selector line per implementing class under a header with the count, project packages first"
	^ AgentLookup new implementorsResultOf: aSelector
]

{ #category : 'private' }
AgentApi >> privateBehaviorNamed: aName [
	"The class or trait called aName, its class side for 'Name class', or nil when there is none"
	| name meta global |
	name := aName asString trimBoth.
	meta := name endsWith: ' class'.
	meta ifTrue: [ name := (name allButLast: 6) trimBoth ].
	global := Smalltalk globals at: name asSymbol ifAbsent: [ ^ nil ].
	(global isClass or: [ global isTrait ]) ifFalse: [ ^ nil ].
	^ meta ifTrue: [ global classSide ] ifFalse: [ global ]
]

{ #category : 'private' }
AgentApi >> privateCompileProblem: aProblem in: aClass source: aSourceString [
	"The error answer for a failed compile: what, where, the compiler's reason, then the offending line.
	In this GT a syntax error is an OCCodeError and an unknown name an OCUndeclaredVariableWarning; both know their position in the source."
	| position line kind reason |
	reason := aProblem messageText ifNil: [ aProblem description ].
	(aProblem respondsTo: #position)
		ifFalse: [ ^ AgentResult error: 'cannot compile in ', aClass name, ': ', aProblem class name, ': ', reason ].
	position := aProblem position ifNil: [ 0 ].
	line := self privateLineAt: position in: aSourceString.
	kind := (aProblem isKindOf: Error) ifTrue: [ 'syntax error' ] ifFalse: [ 'undeclared variable' ].
	^ AgentResult error: kind, ' in ', aClass name, ' at line ', line printString, ': ', reason, String lf,
		'  ', (aSourceString lines at: line ifAbsent: [ '' ]) trimBoth
]

{ #category : 'private' }
AgentApi >> privateLineAt: aPosition in: aSourceString [
	"The line number, from 1, of the character at aPosition; line ends are cr, lf or crlf"
	| line |
	line := 1.
	1 to: (aPosition - 1 min: aSourceString size) do: [ :index |
		| character |
		character := aSourceString at: index.
		(character = Character lf
			or: [ character = Character cr and: [ (aSourceString at: index + 1 ifAbsent: [ nil ]) ~= Character lf ] ])
			ifTrue: [ line := line + 1 ] ].
	^ line
]

{ #category : 'looking up' }
AgentApi >> referencesTo: aClassName [
	"The methods that refer to the class, one Class>>selector line each under a header with the count, project packages first. An unknown class answers the close class names."
	^ AgentLookup new referencesResultOf: aClassName
]

{ #category : 'changing and running' }
AgentApi >> runExample: aSelector in: aClassName [
	"Run one gtExample and answer pass, fail (with the line, expected and actual) or error (with the line and the error). A fail or an error is an error answer, and so is a class, a selector or a method that is not an example."
	| class example |
	class := self privateBehaviorNamed: aClassName.
	class ifNil: [ ^ AgentResult error: 'unknown class: ', aClassName asString ].
	(class includesSelector: aSelector asSymbol)
		ifFalse: [ ^ AgentResult error: 'unknown example: ', class name, '>>', aSelector ].
	example := (class >> aSelector asSymbol) gtExample.
	example ifNil: [ ^ AgentResult error: 'not an example: ', class name, '>>', aSelector ].
	^ (AgentRunOutcome of: example) asAgentResult
]

{ #category : 'changing and running' }
AgentApi >> runExamplesIn: aClassOrPackageName [
	"Run every gtExample of a class or of a package's classes: the argument is a class name, or a package name when no class has that name. Answers the counts first, then only the examples that are red or erroring, sorted by name. An error answer unless all are green."
	| name classes |
	name := aClassOrPackageName asString trimBoth.
	classes := (self privateBehaviorNamed: name)
		ifNotNil: [ :class | { class } ]
		ifNil: [ (PackageOrganizer default packageNamed: name ifAbsent: [ nil ])
			ifNil: [ ^ AgentResult error: 'unknown class or package: ', name ]
			ifNotNil: [ :package | package definedClasses asArray ] ].
	^ (AgentRunReport of: (classes flatCollect: [ :each | each gtExamples ]) titled: name) asAgentResult
]

{ #category : 'looking up' }
AgentApi >> sendersOf: aSelector limit: anInteger [
	"The methods that send aSelector, one Class>>selector line each under a header with the count, at most anInteger of them.
	Project packages come first, then the rest, each group sorted. A project package is one outside the GT and Pharo distribution: GT's baseline does not load it, none of its methods has its source in the Pharo sources file, and it is not a baseline (AgentLookup>>isProjectPackage:). Iceberg is not asked, so it holds whether or not the repository is registered with it."
	^ AgentLookup new sendersResultOf: aSelector limit: anInteger
]
