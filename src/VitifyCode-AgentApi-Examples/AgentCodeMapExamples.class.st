"
What `AgentCodeMap` writes for a list of packages: one line per class, its selectors under it, the same text every time. Asserted on the fixture package, whose facts do not move.
"
Class {
	#name : 'AgentCodeMapExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'private' }
AgentCodeMapExamples >> classLinesOf: aText [
	"The lines of a map that describe a class: not empty, not a heading, not indented"
	^ aText lines reject: [ :each |
		each isEmpty or: [ (each beginsWith: '#') or: [ (each beginsWith: ' ') or: [ each beginsWith: '(' ] ] ] ]
]

{ #category : 'private' }
AgentCodeMapExamples >> fixtureMapText [
	^ (AgentCodeMap forPackages: #('VitifyCode-AgentApi-Fixtures')) text
]

{ #category : 'examples' }
AgentCodeMapExamples >> mapHasOneLinePerClass [
	"Each of the six fixture classes has exactly one line: name, superclass, the start of its comment"
	<gtExample>
	| lines |
	lines := self classLinesOf: self fixtureMapText.
	self assert: lines size equals: 6.
	AgentFixture classNames do: [ :each |
		self assert: (lines count: [ :line | line beginsWith: each, ' < ' ]) equals: 1 ].
	self assert: ((lines at: 3) beginsWith: 'AgentFixtureCircle < AgentFixtureShape: A circle.').
	^ lines
]

{ #category : 'examples' }
AgentCodeMapExamples >> mapIsDeterministic [
	"The same code gives the same text, whatever the order the packages are asked in"
	<gtExample>
	| packages first second reversed |
	packages := #('VitifyCode-AgentApi-Fixtures' 'VitifyCode-AgentApi').
	first := (AgentCodeMap forPackages: packages) text.
	second := (AgentCodeMap forPackages: packages) text.
	reversed := (AgentCodeMap forPackages: packages reversed) text.
	self assert: first equals: second.
	self assert: first equals: reversed.
	self assert: (self classLinesOf: self fixtureMapText) equals: (self classLinesOf: self fixtureMapText) sorted.
	^ first
]

{ #category : 'examples' }
AgentCodeMapExamples >> mapIsShortForTheFixture [
	"Small enough to be the first thing an agent reads: no long line, a handful of lines per class"
	<gtExample>
	| lines |
	lines := self fixtureMapText lines.
	self assert: lines size <= 40.
	self assert: (lines allSatisfy: [ :each | each size <= AgentCodeMap maxLineSize ]).
	^ lines
]

{ #category : 'examples' }
AgentCodeMapExamples >> mapListsExtensions [
	"A method a package adds to a class of another package is listed under that package, marked as an extension"
	<gtExample>
	| text |
	text := AgentFixture withScratchExamplesDo: [ :scratch |
		[ AgentFixtureShape compile: 'scratchExtension ^ 1' classified: '*', AgentFixture scratchPackageName.
		(AgentCodeMap forPackages: { AgentFixture scratchPackageName }) text ]
			ensure: [ AgentFixtureShape removeSelector: #scratchExtension ] ].
	self assert: (text lines includes: 'AgentFixtureShape (extension)').
	self assert: (text lines includes: '  inst: scratchExtension').
	self assert: (AgentFixtureShape includesSelector: #scratchExtension) not.
	self assert: (self fixtureMapText includesSubstring: 'scratchExtension') not.
	^ text
]

{ #category : 'examples' }
AgentCodeMapExamples >> mapListsSelectors [
	"Under a class line: its class side selectors, then its instance side selectors, each sorted"
	<gtExample>
	| lines index |
	lines := self fixtureMapText lines.
	index := lines indexOf: (lines detect: [ :each | each beginsWith: 'AgentFixtureCanvas < Object: ' ]).
	self assert: (lines at: index + 1) equals: '  class: sample'.
	self assert: (lines at: index + 2) equals: '  inst: add: initialize largest shapes totalArea'.
	self assert: (lines includes: '  inst: area describe name').
	^ lines
]

{ #category : 'examples' }
AgentCodeMapExamples >> mapNamesThePackage [
	"A heading per package, with its number of classes"
	<gtExample>
	| text |
	text := self fixtureMapText.
	self assert: (text lines includes: '## VitifyCode-AgentApi-Fixtures (6 classes)').
	^ text
]

{ #category : 'examples' }
AgentCodeMapExamples >> unknownPackageIsALineNotAnError [
	<gtExample>
	| text |
	text := (AgentCodeMap forPackages: #('No-Such-Package-At-All')) text.
	self assert: (text lines includes: '## No-Such-Package-At-All').
	self assert: (text lines includes: '(no such package in the image)').
	^ text
]
