"
The six lookups of `AgentApi`: senders, implementors, references, examples, a class summary and the context pack that composes them.

They assert on the facts stated in `AgentFixture`'s class comment. `area` is a common selector in a full image, so the examples check that the fixture's methods are in the answer and where they stand, never that they are the whole answer.

The methods in the `asserting` protocol read an answer back: its first line is a header, the lines after it are `Class>>selector`.
"
Class {
	#name : 'AgentApiLookupExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'asserting' }
AgentApiLookupExamples >> assertProjectLinesFirst: lines [
	"Every line of a project package stands before every other line, and each of the two groups is sorted"
	| flags project others |
	flags := lines collect: [ :each | self isProjectLine: each ].
	project := (1 to: lines size) select: [ :index | flags at: index ] thenCollect: [ :index | lines at: index ].
	others := (1 to: lines size) reject: [ :index | flags at: index ] thenCollect: [ :index | lines at: index ].
	self assert: lines asArray equals: project asArray , others asArray.
	self assert: project asArray equals: (AgentResult sortedLines: project).
	self assert: others asArray equals: (AgentResult sortedLines: others).
	^ lines
]

{ #category : 'examples - examples' }
AgentApiLookupExamples >> classWithoutExamplesSaysSo [
	"A class no gtExample refers to answers a count of zero and says why, and it is not an error"
	<gtExample>
	| result |
	result := AgentFixture withScratchExamplesDo: [ :aClass | AgentApi new examplesFor: aClass name ].
	self assert: result isError not.
	self
		assert: result text
		equals: 'examples for ' , AgentFixture scratchClassName , ': 0 (no gtExample refers to it)'.
	self assert: ((AgentApi new examplesFor: #AgentFixtureCanvsa) text beginsWith: 'no class named AgentFixtureCanvsa. Close names: AgentFixtureCanvas').
	^ result
]

{ #category : 'examples - context' }
AgentApiLookupExamples >> contextDepthMustBePositive [
	"A depth that is not a positive integer is an error that says so; an unknown class answers the close names"
	<gtExample>
	| result |
	result := AgentApi new contextFor: #AgentFixtureCanvas depth: 0.
	self assert: result isError.
	self assert: (result text includesSubstring: 'depth must be a positive integer').
	self assert: (AgentApi new contextFor: #AgentFixtureCanvas depth: 'two') isError.
	result := AgentApi new contextFor: #AgentFixtureCanvsa depth: 1.
	self assert: result isError not.
	self assert: (result text beginsWith: 'no class named AgentFixtureCanvsa. Close names: AgentFixtureCanvas').
	^ result
]

{ #category : 'examples - context' }
AgentApiLookupExamples >> depthOneHasClassAndSenders [
	"One call answers the class, its source, who refers to it and who sends its selectors, the likely callers first"
	<gtExample>
	| result lines senders count class |
	result := AgentApi new contextFor: #AgentFixtureCircle depth: 1.
	self assert: result isError not.
	self assert: result truncated not.
	lines := result text lines.
	self assert: lines first equals: 'context for AgentFixtureCircle, depth 1'.
	class := self linesOfSection: 'class ==' in: result.
	self assert: class first equals: 'AgentFixtureCircle'.
	self assert: (class includes: 'superclass: AgentFixtureShape').
	self assert: (class includes: 'instance variables: radius').
	self assert: (lines includes: '== methods (4) ==').
	self assert: (result text includesSubstring: 'AgentFixtureCircle>>area' , String lf , 'area' , String lf , String tab , '^ Float pi * radius * radius').
	self assert: (result text includesSubstring: 'AgentFixtureCircle class>>radius:' , String lf , 'radius: aNumber').
	self assert: ((self linesOfSection: 'referenced by' in: result) includes: 'AgentFixtureCanvas class>>sample').
	senders := self linesOfSection: 'senders of its selectors' in: result.
	count := (self methodLinesOf: (AgentApi new sendersOf: #area limit: 1000)) size.
	self
		assert: (senders detect: [ :each | each beginsWith: 'area (' ])
		equals: 'area (' , count printString , '): AgentFixtureCanvas>>largest, AgentFixtureCanvas>>totalArea, AgentFixtureShape>>describe and ' , (count - 3) printString , ' more'.
	self assert: (senders anySatisfy: [ :each | each beginsWith: 'radius: (' ]).
	self assert: (lines includes: 'uses: AgentFixtureShape, Float').
	self assert: ((lines detect: [ :each | each beginsWith: 'used by: ' ]) includesSubstring: 'AgentFixtureCanvas').
	self assert: (lines includes: 'subclasses: AgentFixtureCircle, AgentFixtureSquare') not.
	^ result
]

{ #category : 'examples - context' }
AgentApiLookupExamples >> depthTwoAddsCollaborators [
	"Depth 1 names the collaborators; depth 2 adds the summary of each one in a project package; depth 3 goes one step further"
	<gtExample>
	| one two three near |
	one := AgentApi new contextFor: #AgentFixtureCanvas depth: 1.
	two := AgentApi new contextFor: #AgentFixtureCanvas depth: 2.
	three := AgentApi new contextFor: #AgentFixtureCanvas depth: 3.
	self assert: two isError not.
	self assert: two truncated not.
	self assert: two text lines first equals: 'context for AgentFixtureCanvas, depth 2'.
	self assert: (one text lines includes: 'uses: AgentFixtureCircle, AgentFixtureSquare, OrderedCollection').
	self assert: (two text lines includes: 'uses: AgentFixtureCircle, AgentFixtureSquare, OrderedCollection').
	self assert: (self linesOfSection: 'collaborators at distance 1' in: one) isEmpty.
	self assert: (one text lines includes: 'instance variables: radius') not.
	near := self linesOfSection: 'collaborators at distance 1' in: two.
	self assert: (near includes: 'AgentFixtureCircle').
	self assert: (near includes: 'instance variables: radius').
	self assert: (near includes: 'AgentFixtureSquare').
	self assert: (near includes: 'instance variables: side').
	self assert: (near includes: 'superclass: AgentFixtureShape').
	self assert: (near includes: '  area (2 lines)').
	self assert: (near includes: 'OrderedCollection') not.
	self assert: (two text lines includes: 'superclass: SequenceableCollection') not.
	self assert: (two text lines includes: 'subclasses: AgentFixtureCircle, AgentFixtureSquare') not.
	self assert: ((self linesOfSection: 'collaborators at distance 2' in: three) includes: 'subclasses: AgentFixtureCircle, AgentFixtureSquare').
	self assert: (self linesOfSection: 'collaborators at distance 1' in: three) equals: near.
	^ two
]

{ #category : 'examples - examples' }
AgentApiLookupExamples >> examplesCoveringFixtureClass [
	"The gtExamples that refer to AgentFixtureCanvas are listed, and nothing that is not a gtExample"
	<gtExample>
	| result lines |
	result := AgentApi new examplesFor: #AgentFixtureCanvas.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: result text lines first equals: 'examples for AgentFixtureCanvas: ' , lines size printString.
	self assert: (lines includes: 'AgentFixtureExamples>>sampleCanvasAddsUp').
	lines do: [ :each |
		self assert: ((self methodAt: each) hasPragmaNamed: #gtExample).
		self assert: ((self methodAt: each) referencedClasses includes: AgentFixtureCanvas) ].
	self assertProjectLinesFirst: lines.
	^ result
]

{ #category : 'examples - context' }
AgentApiLookupExamples >> examplesDoNotCountAsCollaborators [
	"A class whose examples or tests refer to the subject is listed under examples, not summarised as a collaborator: however many examples are written about a class, its pack keeps its room for the code it works with"
	<gtExample>
	| pack near |
	pack := AgentApi new contextFor: #AgentFixtureCanvas depth: 2.
	near := self linesOfSection: 'collaborators at distance 1' in: pack.
	self assert: (near includes: 'AgentFixtureCircle').
	self assert: (near includes: 'AgentFixtureExamples') not.
	self assert: (near includes: 'AgentApiLookupExamples') not.
	self assert: ((self linesOfSection: 'examples' in: pack) includes: 'AgentFixtureExamples>>sampleCanvasAddsUp').
	^ pack
]

{ #category : 'examples - size budget' }
AgentApiLookupExamples >> farCollaboratorsAreCutBeforeNearOnes [
	"Whatever the budget, the pack fits it, and no summary at distance 1 is cut while one at distance 2 is left"
	<gtExample>
	| texts |
	texts := #(8000 5000 3500 2500 1500) collect: [ :max |
		| text result near far |
		text := (AgentLookupPack lookup: AgentLookup new subject: AgentFixtureCanvas depth: 3)
			maxSize: max;
			text.
		self assert: text size <= max.
		self assert: text lines first equals: 'context for AgentFixtureCanvas, depth 3'.
		result := AgentResult text: text.
		near := self linesOfSection: 'cut to fit ' , max printString , ' characters' in: result.
		far := (self linesOfSection: 'collaborators at distance 2' in: result) count: [ :each | each beginsWith: 'superclass: ' ].
		(near anySatisfy: [ :each | each beginsWith: 'collaborators at distance 1:' ])
			ifTrue: [ self assert: far equals: 0 ].
		(near anySatisfy: [ :each | each beginsWith: 'methods: names only' ])
			ifTrue: [ self assert: (near includes: 'methods: source left out, names and line counts kept') ].
		text ].
	self assert: ((texts last: 4) allSatisfy: [ :each | each includesSubstring: '== cut to fit ' ]).
	^ texts
]

{ #category : 'examples - implementors' }
AgentApiLookupExamples >> implementorsOfPolymorphicSelector [
	"Every class of the fixture that implements area is listed, before any implementor from GT or Pharo"
	<gtExample>
	| result lines |
	result := AgentApi new implementorsOf: #area.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: result text lines first equals: 'implementors of #area: ' , lines size printString.
	AgentFixture knownImplementorsOfArea do: [ :each |
		self assert: (lines includes: each , '>>area') ].
	self assert: (lines first: 3) asArray equals: #('AgentFixtureCircle>>area' 'AgentFixtureShape>>area' 'AgentFixtureSquare>>area').
	self assert: lines size > 3.
	self assertProjectLinesFirst: lines.
	self assert: (AgentApi new implementorsOf: 'area') text equals: result text.
	^ result
]

{ #category : 'examples - implementors' }
AgentApiLookupExamples >> implementorsOfUnknownSelector [
	"A selector nobody implements answers a count of zero and no lines, not an error"
	<gtExample>
	| result |
	result := AgentApi new implementorsOf: #zorkNobodyImplementsThis.
	self assert: result isError not.
	self assert: result text equals: 'implementors of #zorkNobodyImplementsThis: 0'.
	self assert: (AgentApi new implementorsOf: 'zork nobody: even interned this') isError not.
	^ result
]

{ #category : 'asserting' }
AgentApiLookupExamples >> isProjectLine: aLine [
	"Whether the method a Class>>selector line names is in a project package"
	^ AgentLookup new isProjectPackage: (self methodAt: aLine) package
]

{ #category : 'asserting' }
AgentApiLookupExamples >> linesOfSection: aTitle in: aResult [
	"The lines of a context pack under the section whose title starts with aTitle, up to the next section"
	| lines start end |
	lines := aResult text lines.
	start := lines detectIndex: [ :each | each beginsWith: '== ' , aTitle ] ifNone: [ ^ #() ].
	end := (start + 1 to: lines size)
		detect: [ :index | (lines at: index) beginsWith: '== ' ]
		ifNone: [ lines size + 1 ].
	^ (lines copyFrom: start + 1 to: end - 1) asArray
]

{ #category : 'examples - size budget' }
AgentApiLookupExamples >> longMethodListBecomesNamesOnly [
	"A class with 230 methods: names with line counts do not fit, so the pack and the summary list the names only, and say so"
	<gtExample>
	| results pack summary |
	results := self withScratchClassOf: 230 methodsDo: [ :aClass |
		{AgentApi new contextFor: aClass name depth: 1. AgentApi new classSummaryOf: aClass name} ].
	pack := results first.
	self assert: pack isError not.
	self assert: pack truncated not.
	self assert: pack text size <= AgentResult maxTextSize.
	self assert: ((self linesOfSection: 'methods (233)' in: pack) anySatisfy: [ :each |
		(each beginsWith: 'instance methods (233), names only: ') and: [ each endsWith: ' greenExample redExample' ] ]).
	self assert: (pack text includesSubstring: 'generatedMethodNumber230 (') not.
	self assert: ((self linesOfSection: 'cut to fit' in: pack) includes: 'methods: names only, no line counts').
	summary := results last.
	self assert: summary isError not.
	self assert: summary truncated not.
	self assert: summary text size <= AgentResult maxTextSize.
	self assert: (summary text lines anySatisfy: [ :each | each beginsWith: 'instance methods (233), names only: erroringExample generatedMethodNumber1 ' ]).
	self assert: summary text lines last equals: '[cut to fit 8000 characters: method names only, no line counts]'.
	^ pack
]

{ #category : 'asserting' }
AgentApiLookupExamples >> methodAt: aLine [
	"The method a Class>>selector line names"
	| index className selector class |
	index := aLine indexOfSubCollection: '>>'.
	className := aLine first: index - 1.
	selector := (aLine allButFirst: index + 1) asSymbol.
	class := (className endsWith: ' class')
		ifTrue: [ (Smalltalk globals at: (className allButLast: 6) asSymbol) class ]
		ifFalse: [ Smalltalk globals at: className asSymbol ].
	^ class >> selector
]

{ #category : 'asserting' }
AgentApiLookupExamples >> methodLinesOf: aResult [
	"The lines after the header"
	^ aResult text lines allButFirst
]

{ #category : 'examples - context' }
AgentApiLookupExamples >> packListsExamples [
	"The pack lists the gtExamples that refer to the class, the same ones examplesFor: answers, and says so when there are none"
	<gtExample>
	| result examples none |
	result := AgentApi new contextFor: #AgentFixtureCanvas depth: 1.
	examples := self linesOfSection: 'examples (' in: result.
	self assert: (examples includes: 'AgentFixtureExamples>>sampleCanvasAddsUp').
	self assert: examples equals: (self methodLinesOf: (AgentApi new examplesFor: #AgentFixtureCanvas)) asArray.
	self assert: (result text lines includes: '== examples (' , examples size printString , ') ==').
	none := AgentFixture withScratchExamplesDo: [ :aClass | AgentApi new contextFor: aClass name depth: 1 ].
	self assert: (self linesOfSection: 'examples (0)' in: none) equals: #('none: no gtExample refers to it').
	^ result
]

{ #category : 'examples - size budget' }
AgentApiLookupExamples >> packStaysUnderCap [
	"A class with 120 methods of five lines: its source does not fit in one answer, so the pack keeps the names and line counts, stays under the cap, and is not cut blindly"
	<gtExample>
	| result |
	result := self withScratchClassOf: 120 methodsDo: [ :aClass | AgentApi new contextFor: aClass name depth: 2 ].
	self assert: result isError not.
	self assert: result text size <= AgentResult maxTextSize.
	self assert: result truncated not.
	self assert: (result text endsWith: AgentResult truncationMark) not.
	self assert: result text lines first equals: 'context for ' , AgentFixture scratchClassName , ', depth 2'.
	self assert: ((self linesOfSection: 'methods (123)' in: result) includes: '  generatedMethodNumber120 (5 lines)').
	self assert: (result text includesSubstring: 'filler') not.
	self assert: ((self linesOfSection: 'collaborators at distance 1' in: result) includes: 'AgentFixtureCanvas').
	self assert: ((self linesOfSection: 'collaborators at distance 1' in: result) includes: '  totalArea (2 lines)').
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> projectPackagesAreThoseOutsideTheDistribution [
	"What 'project packages first' means: the fixture and our own baseline are; Pharo's kernel, a GT package and GT's baseline are not"
	<gtExample>
	| lookup |
	lookup := AgentLookup new.
	self assert: (lookup isProjectPackage: AgentFixture package).
	self assert: (lookup isProjectPackage: AgentApi package).
	self assert: (lookup isProjectPackage: Object package) not.
	self assert: (lookup isProjectPackage: GtExample package) not.
	self assert: (lookup isProjectPackage: BaselineOfMyGtMcp package).
	self assert: (lookup isProjectPackage: BaselineOfGToolkit package) not.
	^ lookup
]

{ #category : 'examples - references' }
AgentApiLookupExamples >> referencesToFixtureClass [
	"AgentFixtureCanvas class>>sample refers to AgentFixtureCircle, and no other method of the fixture does"
	<gtExample>
	| result lines |
	result := AgentApi new referencesTo: #AgentFixtureCircle.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: result text lines first equals: 'references to AgentFixtureCircle: ' , lines size printString.
	self assert: (lines includes: 'AgentFixtureCanvas class>>sample').
	self
		assert: (lines select: [ :each | (self methodAt: each) package == AgentFixture package ]) asArray
		equals: #('AgentFixtureCanvas class>>sample').
	self assertProjectLinesFirst: lines.
	self assert: (AgentApi new referencesTo: 'AgentFixtureCircle') text equals: result text.
	self assert: ((self methodLinesOf: (AgentApi new referencesTo: #AgentFixtureSquare)) includes: 'AgentFixtureCanvas class>>sample').
	^ result
]

{ #category : 'examples - references' }
AgentApiLookupExamples >> referencesToUnknownClassSuggestsNames [
	"A misspelt class name answers the close class names, and it is not an error"
	<gtExample>
	| result |
	result := AgentApi new referencesTo: #AgentFixtureCircel.
	self assert: result isError not.
	self assert: (result text beginsWith: 'no class named AgentFixtureCircel. Close names: AgentFixtureCircle').
	self assert: result text lines size equals: 1.
	self assert: (AgentApi new referencesTo: 'Qqzzxxyy') text equals: 'no class named Qqzzxxyy'.
	self assert: (AgentApi new referencesTo: 'Qqzzxxyy') isError not.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersAcceptAString [
	"A selector given as a string answers what the symbol answers"
	<gtExample>
	| result |
	result := AgentApi new sendersOf: 'area' limit: 5.
	self assert: result isError not.
	self assert: result text equals: (AgentApi new sendersOf: #area limit: 5) text.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersLimitMustBePositive [
	"A limit that is not a positive integer is an error that says so, not an exception"
	<gtExample>
	| result |
	result := AgentApi new sendersOf: #area limit: 0.
	self assert: result isError.
	self assert: (result text includesSubstring: 'limit').
	self assert: (AgentApi new sendersOf: #area limit: nil) isError.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersOfKnownSelector [
	"The three senders the fixture states are in the answer as Class>>selector lines, before any sender from GT or Pharo"
	<gtExample>
	| result lines |
	result := AgentApi new sendersOf: #area limit: 1000.
	self assert: result isError not.
	self assert: (result text lines first beginsWith: 'senders of #area: ').
	lines := self methodLinesOf: result.
	AgentFixture knownSendersOfArea do: [ :each |
		self assert: (lines includes: each).
		self assert: (self isProjectLine: each) ].
	self assert: lines size > 3.
	self assert: (lines anySatisfy: [ :each | (self isProjectLine: each) not ]).
	self assertProjectLinesFirst: lines.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersOfUnknownSelectorIsEmptyNotError [
	"A selector nobody sends answers a count of zero and no lines"
	<gtExample>
	| result |
	result := AgentApi new sendersOf: #zorkNobodySendsThis limit: 10.
	self assert: result isError not.
	self assert: result text equals: 'senders of #zorkNobodySendsThis: 0'.
	self assert: (AgentApi new sendersOf: 'zork nobody: even interned this' limit: 10) isError not.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersRespectLimit [
	"A limit of two answers the first two lines of the whole answer, and the header says how many there are"
	<gtExample>
	| result lines all |
	result := AgentApi new sendersOf: #area limit: 2.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: lines size equals: 2.
	all := self methodLinesOf: (AgentApi new sendersOf: #area limit: 1000).
	self assert: lines asArray equals: (all first: 2) asArray.
	self assert: result text lines first equals: 'senders of #area: ' , all size printString , ', showing the first 2 (project packages first)'.
	self assert: result truncated not.
	^ result
]

{ #category : 'examples - class summary' }
AgentApiLookupExamples >> summaryHasSuperclassAndIvars [
	"The block starts with the class name, then its superclass, package, instance variables and subclasses"
	<gtExample>
	| result lines |
	result := AgentApi new classSummaryOf: #AgentFixtureCircle.
	self assert: result isError not.
	lines := result text lines.
	self assert: lines first equals: 'AgentFixtureCircle'.
	self assert: (lines includes: 'superclass: AgentFixtureShape').
	self assert: (lines includes: 'package: VitifyCode-AgentApi-Fixtures').
	self assert: (lines includes: 'instance variables: radius').
	self assert: (lines noneSatisfy: [ :each | each beginsWith: 'subclasses:' ]).
	lines := (AgentApi new classSummaryOf: 'AgentFixtureShape') text lines.
	self assert: (lines includes: 'superclass: Object').
	self assert: (lines includes: 'subclasses: AgentFixtureCircle, AgentFixtureSquare').
	self assert: (lines noneSatisfy: [ :each | each beginsWith: 'instance variables:' ]).
	self assert: ((AgentApi new classSummaryOf: #AgentFixtureCircel) text beginsWith: 'no class named AgentFixtureCircel. Close names: AgentFixtureCircle').
	^ result
]

{ #category : 'examples - class summary' }
AgentApiLookupExamples >> summaryIncludesClassComment [
	"The comment is in the block on one line; a long one is cut and says so; a class without one says none"
	<gtExample>
	| result lines scratch |
	result := AgentApi new classSummaryOf: #AgentFixtureCircle.
	self assert: (result text lines includes: 'comment: A circle. One of the three implementors of `area`.').
	lines := (AgentApi new classSummaryOf: #AgentFixtureCanvas) text lines.
	self assert: (lines anySatisfy: [ :each |
		(each beginsWith: 'comment: Holds shapes.') and: [ each endsWith: '`AgentFixtureCircle` and `AgentFixtureSquare`.' ] ]).
	scratch := AgentFixture withScratchExamplesDo: [ :aClass |
		| without |
		without := (AgentApi new classSummaryOf: aClass name) text.
		aClass comment: (String new: 1000 withAll: $x).
		{without. (AgentApi new classSummaryOf: aClass name) text} ].
	self assert: (scratch first lines includes: 'comment: none').
	self assert: (scratch last lines includes: 'comment: ' , (String new: 400 withAll: $x) , ' [comment cut: 400 of 1000 characters]').
	^ result
]

{ #category : 'examples - class summary' }
AgentApiLookupExamples >> summaryListsMethodsWithLineCounts [
	"Each side lists its methods sorted, each with the number of lines of its source"
	<gtExample>
	| result lines start |
	result := AgentApi new classSummaryOf: #AgentFixtureCanvas.
	self assert: result isError not.
	lines := result text lines.
	self assert: (lines includes: 'instance variables: shapes').
	start := lines indexOf: 'class methods (1):'.
	self assert: start > 0.
	self assert: (lines at: start + 1) equals: '  sample (6 lines)'.
	self assert: (lines at: start + 2) equals: 'instance methods (5):'.
	self
		assert: (lines copyFrom: start + 3 to: lines size) asArray
		equals: (#(#add: #initialize #largest #shapes #totalArea) collect: [ :each |
			'  ' , each , ' (' , (AgentFixtureCanvas >> each) sourceCode lineCount printString , ' lines)' ]).
	self assert: lines last equals: '  totalArea (2 lines)'.
	^ result
]

{ #category : 'examples - size budget' }
AgentApiLookupExamples >> truncationIsStatedInText [
	"A pack that was cut ends with a section that says what was cut; a pack that fits has no such section"
	<gtExample>
	| result |
	result := self packStaysUnderCap.
	self
		assert: (self linesOfSection: 'cut to fit 8000 characters' in: result)
		equals: #('methods: source left out, names and line counts kept').
	self assert: result text lines last equals: 'methods: source left out, names and line counts kept'.
	self assert: ((AgentApi new contextFor: #AgentFixtureCanvas depth: 1) text includesSubstring: 'cut to fit') not.
	self assert: ((AgentApi new contextFor: #AgentFixtureCanvas depth: 3) text lines includes: '== cut to fit 8000 characters ==').
	self assert: (AgentApi new contextFor: #AgentFixtureCanvas depth: 3) truncated not.
	^ result
]

{ #category : 'asserting' }
AgentApiLookupExamples >> withScratchClassOf: anInteger methodsDo: aBlock [
	"Evaluate aBlock with the scratch class of the fixture, grown by anInteger generated methods of five lines each. The class is removed afterwards."
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		1 to: anInteger do: [ :index |
			aClass
				compile: (String cr join: {
					'generatedMethodNumber' , index printString.
					'	"filler: a comment long enough to make the source of this class too big for one answer"'.
					'	| value |'.
					'	value := ' , index printString , '.'.
					'	^ value'})
				classified: 'generated' ].
		aBlock value: aClass ]
]
