"
What counts as project code, as opposed to the code that comes with GT and Pharo. Lookups put project code first and error summaries show project frames only, so both must ask the same rule.
"
Class {
	#name : 'AgentProjectPackagesExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentProjectPackagesExamples >> answerIsRemembered [
	"The rule is asked for every frame of a stack and every method of a list, so a second question about a package costs a lookup"
	<gtExample>
	| rule first |
	rule := AgentProjectPackages new.
	first := rule isProject: AgentFixture package.
	self assert: (rule rememberedNames includes: AgentFixture package name asString).
	self assert: (rule isProject: AgentFixture package) equals: first.
	^ rule
]

{ #category : 'examples' }
AgentProjectPackagesExamples >> fixtureIsProjectCode [
	<gtExample>
	| rule |
	rule := AgentProjectPackages default.
	self assert: (rule isProject: AgentFixture package).
	self assert: (rule isProject: AgentApi package).
	^ rule
]

{ #category : 'examples' }
AgentProjectPackagesExamples >> gtIsNotProjectCode [
	"GT's own packages and GT's baselines"
	<gtExample>
	| rule |
	rule := AgentProjectPackages default.
	self assert: (rule isProject: GtLMcpServer package) not.
	self assert: (rule isProject: (Smalltalk globals at: #BaselineOfGToolkit) package) not.
	^ rule
]

{ #category : 'examples' }
AgentProjectPackagesExamples >> lookupsAndErrorSummariesAskTheSameRule [
	"For every package in the image, the three answers agree"
	<gtExample>
	| rule lookup filter disagreeing |
	rule := AgentProjectPackages default.
	lookup := AgentLookup new.
	filter := AgentErrorFrameFilter new.
	disagreeing := PackageOrganizer default packages select: [ :each |
		(lookup isProjectPackage: each) ~= (rule isProject: each)
			or: [ (filter isProjectMethod: (each methods ifEmpty: [ nil ] ifNotEmpty: [ :methods | methods anyOne ]))
					~= ((each methods isEmpty) or: [ rule isProject: each ]) ] ].
	self assert: (disagreeing collect: [ :each | each name ]) asArray equals: #().
	^ rule
]

{ #category : 'examples' }
AgentProjectPackagesExamples >> noPackageIsNotProjectCode [
	<gtExample>
	| rule |
	rule := AgentProjectPackages default.
	self assert: (rule isProject: nil) not.
	^ rule
]

{ #category : 'examples' }
AgentProjectPackagesExamples >> pharoIsNotProjectCode [
	<gtExample>
	| rule |
	rule := AgentProjectPackages default.
	self assert: (rule isProject: Object package) not.
	self assert: (rule isProject: OrderedCollection package) not.
	^ rule
]

{ #category : 'examples' }
AgentProjectPackagesExamples >> projectBaselineIsProjectCode [
	"A baseline we wrote is our code; only the baselines GT is loaded from are GT's"
	<gtExample>
	| rule |
	rule := AgentProjectPackages default.
	self assert: (rule isProject: (Smalltalk globals at: #BaselineOfMyGtMcp) package).
	^ rule
]
