"
`AgentApi>>defineClass:superclass:instanceVariables:package:`: a new class, and a new shape for one that exists.

Every example works in the scratch package of `AgentFixture withScratchExamplesDo:`, and removes the classes it defines, so nothing outlives its example.
"
Class {
	#name : 'AgentApiDefineClassExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentApiDefineClassExamples >> classSideIsRefused [
	"The shape of a class side is not defined here: the answer says so and nothing changes"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new defineClass: aClass name, ' class' superclass: #Object instanceVariables: 'count' package: aClass package name.
		self assert: result isError.
		self assert: result text equals: 'cannot define a class side: AgentFixtureScratchExamples class'.
		self assert: aClass class instVarNames isEmpty.
		result ]
]

{ #category : 'examples' }
AgentApiDefineClassExamples >> definesNewClass [
	"A class that does not exist is created with its superclass, instance variables and package, and the answer names them"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		[ | result created |
			result := AgentApi new defineClass: #AgentFixtureScratchSecond superclass: #AgentFixtureShape instanceVariables: 'width height' package: aClass package name.
			self assert: result class equals: AgentResult.
			self assert: result isError not.
			created := Smalltalk globals at: #AgentFixtureScratchSecond.
			self assert: created superclass equals: AgentFixtureShape.
			self assert: created instVarNames asArray equals: #(#width #height).
			self assert: created package name equals: aClass package name.
			self assert: result text equals: 'defined AgentFixtureScratchSecond < AgentFixtureShape (width height) in ', aClass package name.
			result ]
			ensure: [ (Smalltalk globals at: #AgentFixtureScratchSecond ifAbsent: [ nil ]) ifNotNil: [ :created | created removeFromSystem ] ] ]
]

{ #category : 'examples' }
AgentApiDefineClassExamples >> emptyInstanceVariablesMeansNone [
	"nil or an empty string defines a class without instance variables"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		aClass addInstVarNamed: 'count'.
		result := AgentApi new defineClass: aClass name superclass: #Object instanceVariables: nil package: aClass package name.
		self assert: result isError not.
		self assert: (Smalltalk globals at: aClass name) instVarNames isEmpty.
		self assert: result text equals: 'redefined AgentFixtureScratchExamples < Object () in ', aClass package name.
		result ]
]

{ #category : 'examples' }
AgentApiDefineClassExamples >> invalidNamesAreErrors [
	"A class name or an instance variable name that is not a valid one is an error answer, and no class is created"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| api badClass badVariable |
		api := AgentApi new.
		badClass := api defineClass: 'not a name' superclass: #Object instanceVariables: '' package: aClass package name.
		badVariable := api defineClass: #AgentFixtureScratchSecond superclass: #Object instanceVariables: 'fine 2bad' package: aClass package name.
		self assert: badClass isError.
		self assert: badClass text equals: 'not a class name: not a name'.
		self assert: badVariable isError.
		self assert: badVariable text equals: 'not an instance variable name: 2bad'.
		self assert: (Smalltalk globals includesKey: #AgentFixtureScratchSecond) not.
		badVariable ]
]

{ #category : 'examples' }
AgentApiDefineClassExamples >> redefiningKeepsTheRest [
	"Defining a class that exists changes its superclass and instance variables, and keeps its methods, its comment and its class side"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result now |
		aClass comment: 'a scratch class'.
		aClass class addInstVarNamed: 'registry'.
		result := AgentApi new defineClass: aClass name superclass: #AgentFixtureShape instanceVariables: 'count label' package: aClass package name.
		now := Smalltalk globals at: aClass name.
		self assert: result isError not.
		self assert: now superclass equals: AgentFixtureShape.
		self assert: now instVarNames asArray equals: #(#count #label).
		self assert: (now includesSelector: #greenExample).
		self assert: now comment equals: 'a scratch class'.
		self assert: now class instVarNames asArray equals: #(#registry).
		self assert: result text equals: 'redefined AgentFixtureScratchExamples < AgentFixtureShape (count label) in ', aClass package name.
		result ]
]

{ #category : 'examples' }
AgentApiDefineClassExamples >> unknownSuperclassIsAnError [
	"A superclass that is not a class is an error answer, and no class is created"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new defineClass: #AgentFixtureScratchSecond superclass: #NoSuchSuperclassAnywhere instanceVariables: '' package: aClass package name.
		self assert: result isError.
		self assert: result text equals: 'unknown superclass: NoSuchSuperclassAnywhere'.
		self assert: (Smalltalk globals includesKey: #AgentFixtureScratchSecond) not.
		result ]
]
