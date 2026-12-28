"
The one object an agent's script talks to: twelve selectors, each answering an `AgentResult`.

Looking up: `sendersOf:limit:`, `implementorsOf:`, `referencesTo:`, `examplesFor:`, `classSummaryOf:`, `contextFor:depth:`.
Changing and running: `compile:in:category:`, `defineClass:superclass:instanceVariables:package:`, `runExample:in:`, `runExamplesIn:`, `diffSinceBaseline`.
The MCP tools: `tool:with:`.

The lookups are done by `AgentLookup`; running examples and SUnit tests answers through `AgentRunOutcome`, `AgentTestOutcome` and `AgentRunReport`; the diff comes from `AgentChangeBaseline`; a compile or a class definition also rewrites the class's Tonel file through `AgentTonelExport`. A script reaches this object through the MCP `evaluate` tool (`AgentScriptEvaluator`); `docs/AGENT-API.md` is the guide for agents.

The protocol is fixed. To add a selector or change what one takes, change `AgentApiExamples>>apiHasTwelveSelectors` first, on its own.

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
AgentApi >> defineClass: aClassName superclass: aSuperclassName instanceVariables: aString package: aPackageName [
	"Create a class, or give one that exists another superclass and other instance variables (names separated by spaces; nil or empty for none). A class that exists keeps its methods, its comment and its class side. The class's Tonel file is rewritten as for a compile. An unknown superclass, a name that is not valid or a class side is the answer, and nothing changes."
	| name superclass variables existing |
	name := aClassName asString trimBoth.
	(name endsWith: ' class') ifTrue: [ ^ AgentResult error: 'cannot define a class side: ', name ].
	(self privateIsIdentifier: name startingUppercase: true) ifFalse: [ ^ AgentResult error: 'not a class name: ', name ].
	superclass := self privateBehaviorNamed: aSuperclassName.
	(superclass isNil or: [ superclass isClass not ])
		ifTrue: [ ^ AgentResult error: 'unknown superclass: ', aSuperclassName asString ].
	variables := (aString ifNil: [ '' ]) asString substrings.
	variables
		detect: [ :each | (self privateIsIdentifier: each startingUppercase: false) not ]
		ifFound: [ :each | ^ AgentResult error: 'not an instance variable name: ', each ].
	existing := Smalltalk globals at: name asSymbol ifAbsent: [ nil ].
	(existing notNil and: [ existing isClass not ])
		ifTrue: [ ^ AgentResult error: 'not a class: ', name ].
	AgentChangeBaseline current.
	^ [ | builder |
		builder := ShiftClassBuilder new.
		existing
			ifNil: [ builder name: name asSymbol ]
			ifNotNil: [ builder fillFor: existing ].
		builder
			superclass: superclass;
			slots: (variables collect: [ :each | each asSymbol asSlot ]);
			package: aPackageName asString.
		builder install.
		AgentTonelExport new exportClassNamed: name.
		AgentResult text: (existing ifNil: [ 'defined ' ] ifNotNil: [ 'redefined ' ]), name, ' < ', superclass name,
			' (', (' ' join: variables), ') in ', aPackageName asString ]
		on: Error
		do: [ :problem | problem return: (AgentResult error: 'cannot define ', name, ': ', problem class name, ': ', (problem messageText ifNil: [ problem description ])) ]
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
AgentApi >> privateClassesNamed: aName [
	"The classes a name stands for: the class of that name, else the classes of the package of that name, else, with a star, those of every package it matches. A string saying what is wrong when there is none."
	| matching |
	(self privateBehaviorNamed: aName) ifNotNil: [ :class | ^ { class instanceSide } ].
	(PackageOrganizer default packageNamed: aName ifAbsent: [ nil ])
		ifNotNil: [ :package | ^ package definedClasses asArray ].
	(aName includes: $*) ifFalse: [ ^ 'unknown class or package: ', aName ].
	matching := PackageOrganizer default packages select: [ :each | aName match: each name ].
	matching isEmpty ifTrue: [ ^ 'no package matches: ', aName ].
	^ (matching asArray sorted: [ :a :b | a name <= b name ]) flatCollect: [ :each | each definedClasses asArray ]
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
AgentApi >> privateIsIdentifier: aString startingUppercase: aBoolean [
	"Whether aString is a name made of letters, digits and underscores that starts with a letter of the case asked for"
	aString isEmpty ifTrue: [ ^ false ].
	(aString first isLetter and: [ aString first isUppercase = aBoolean ]) ifFalse: [ ^ false ].
	^ aString allSatisfy: [ :each | each isAlphaNumeric or: [ each = $_ ] ]
]

{ #category : 'private' }
AgentApi >> privateIsTestClass: aClass [
	^ aClass isClass and: [ aClass isMeta not and: [ aClass inheritsFrom: TestCase ] ]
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

{ #category : 'private' }
AgentApi >> privateRunnablesOf: aClass [
	"The gtExamples of the class, and one TestCase instance for each of its tests when it is a concrete TestCase subclass"
	^ aClass gtExamples asArray,
		(((self privateIsTestClass: aClass) and: [ aClass isAbstract not ])
			ifTrue: [ aClass buildSuite tests asArray ]
			ifFalse: [ #() ])
]

{ #category : 'looking up' }
AgentApi >> referencesTo: aClassName [
	"The methods that refer to the class, one Class>>selector line each under a header with the count, project packages first. An unknown class answers the close class names."
	^ AgentLookup new referencesResultOf: aClassName
]

{ #category : 'changing and running' }
AgentApi >> runExample: aSelector in: aClassName [
	"Run one gtExample, or one test of a TestCase subclass with its setUp and tearDown, and answer pass, fail (with the line, expected and actual) or error (with the line and the error). A fail or an error is an error answer, and so is a class, a selector or a method that is neither an example nor a test."
	| class example |
	class := self privateBehaviorNamed: aClassName.
	class ifNil: [ ^ AgentResult error: 'unknown class: ', aClassName asString ].
	((self privateIsTestClass: class) and: [ class allTestSelectors includes: aSelector asSymbol ])
		ifTrue: [ ^ (AgentRunOutcome of: (class selector: aSelector asSymbol)) asAgentResult ].
	(class includesSelector: aSelector asSymbol)
		ifFalse: [ ^ AgentResult error: 'unknown example: ', class name, '>>', aSelector ].
	example := (class >> aSelector asSymbol) gtExample.
	example ifNil: [ ^ AgentResult error: 'not an example: ', class name, '>>', aSelector ].
	^ (AgentRunOutcome of: example) asAgentResult
]

{ #category : 'changing and running' }
AgentApi >> runExamplesIn: aString [
	"Run every gtExample and every SUnit test of what aString names: a class, a package (when no class has that name), a package pattern with a star ('VitifyCode-Pms-*'), or several of these separated by spaces. Answers the counts first, then only the ones that are red or erroring, sorted by name. An error answer when any is red, and when a name is unknown, in which case nothing runs."
	| title classes |
	title := aString asString trimBoth.
	classes := OrderedCollection new.
	title substrings do: [ :each |
		| found |
		found := self privateClassesNamed: each.
		found isString ifTrue: [ ^ AgentResult error: found ].
		found do: [ :class | (classes includes: class) ifFalse: [ classes add: class ] ] ].
	classes isEmpty ifTrue: [ ^ AgentResult error: 'unknown class or package: ', title ].
	^ (AgentRunReport of: (classes flatCollect: [ :each | self privateRunnablesOf: each ]) titled: title) asAgentResult
]

{ #category : 'looking up' }
AgentApi >> sendersOf: aSelector limit: anInteger [
	"The methods that send aSelector, one Class>>selector line each under a header with the count, at most anInteger of them.
	Project packages come first, then the rest, each group sorted. A project package is one outside the GT and Pharo distribution; the rule is in AgentProjectPackages, and it does not ask Iceberg, so it holds whether or not the repository is registered with it."
	^ AgentLookup new sendersResultOf: aSelector limit: anInteger
]

{ #category : 'the MCP tools' }
AgentApi >> tool: aToolName with: aCollectionOfAssociations [
	"Call one of the MCP server's tools from a script, with the name and the arguments it has as an MCP tool (associations, or a dictionary), and answer its text. The tool's own block runs, so the answer is the one the MCP call gives. evaluate is refused: the script is already in it. An unknown name is answered with the names there are; a tool that fails is an error answer."
	| serverClass server name names arguments |
	name := aToolName asString.
	name = 'evaluate'
		ifTrue: [ ^ AgentResult error: 'evaluate is the tool this script runs in: write the code in the script' ].
	serverClass := Smalltalk globals at: #ClaudeMcpServer ifAbsent: [ ^ AgentResult error: 'no MCP server in this image' ].
	^ [ server := serverClass forScripts.
		names := server toolNames copyWithout: 'evaluate'.
		(names includes: name)
			ifFalse: [ AgentResult error: 'unknown tool: ', name, '. Tools: ', (', ' join: names) ]
			ifTrue: [
				arguments := Dictionary new.
				(aCollectionOfAssociations ifNil: [ #() ]) associationsDo: [ :each | arguments at: each key asString put: each value ].
				AgentResult text: (server answerOfTool: name arguments: arguments) ] ]
		on: Error
		do: [ :problem | problem return: (AgentResult error: name, ' failed: ', problem class name, ': ', (problem messageText ifNil: [ problem description ])) ]
]
