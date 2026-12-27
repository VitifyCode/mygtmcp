"
The one rule for what is project code, as opposed to the code that comes with GT and Pharo. Lookups put project code first (`AgentLookup`), and error summaries show project frames only (`AgentErrorFrameFilter`); both ask here.

A package is part of the distribution, and so not project code, when one of these holds:
- it came with the Pharo image GT is built on: one of its methods has its source in the Pharo sources file, where only what Pharo ships is;
- one of the baselines GT is loaded from (`gtRootBaselineNames`) reaches it, directly or through other baselines; those baselines' own packages count too.

Everything else is project code: our packages, our baselines, and libraries loaded on top of GT. Iceberg is not asked, so the answer is the same whether or not a repository is registered with it.

`AgentProjectPackages default` is shared by the whole image and remembers its answers per package name; `AgentProjectPackages reset` forgets them, for an image whose GT was reloaded.

Known limits, measured on GT v1.1.721: a few compatibility and test-resource packages that GT's baselines do not declare are taken for project code, and in an image whose sources were condensed into the sources file nothing would be.
"
Class {
	#name : 'AgentProjectPackages',
	#superclass : 'Object',
	#instVars : [
		'gtPackageNames',
		'verdicts'
	],
	#classInstVars : [
		'default'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'accessing' }
AgentProjectPackages class >> default [
	"The instance the whole image shares, so the baselines are read once"
	^ default ifNil: [ default := self new ]
]

{ #category : 'accessing' }
AgentProjectPackages class >> gtRootBaselineNames [
	"The baselines a GT distribution is loaded from. What they reach is GT's own code."
	^ #(#BaselineOfGToolkit #BaselineOfGToolkitPrerequisites #BaselineOfGToolkitForPharo9)
]

{ #category : 'accessing' }
AgentProjectPackages class >> reset [
	"Forget the shared instance and what it remembered"
	default := nil
]

{ #category : 'private' }
AgentProjectPackages >> comesWithPharo: aPackage [
	"Only the code of the Pharo image GT is built on has its source in the .sources file (index 1); everything loaded later, GT included, is in the .changes file"
	^ aPackage methods anySatisfy: [ :each |
		(SourceFiles fileIndexFromSourcePointer: each sourcePointer) = 1 ]
]

{ #category : 'private' }
AgentProjectPackages >> computeGtPackageNames [
	"The packages declared by GT's root baselines and by every baseline they reach, with the baselines' own packages"
	| names seen todo |
	names := Set new.
	seen := Set new.
	todo := OrderedCollection withAll: self class gtRootBaselineNames.
	[ todo isEmpty ] whileFalse: [ | name |
		name := todo removeFirst asSymbol.
		(seen includes: name) ifFalse: [
			seen add: name.
			names add: name asString.
			(Smalltalk globals at: name ifAbsent: [ nil ]) ifNotNil: [ :baseline |
				[ baseline project version spec packages list do: [ :member | | spec |
					spec := member spec.
					(spec respondsTo: #projectReference)
						ifTrue: [ todo add: spec projectReference className ]
						ifFalse: [ names add: spec name asString ] ] ]
					on: Error
					do: [ :error | "a baseline that cannot be read declares nothing" ] ] ] ].
	^ names
]

{ #category : 'private' }
AgentProjectPackages >> gtPackageNames [
	^ gtPackageNames ifNil: [ gtPackageNames := self computeGtPackageNames ]
]

{ #category : 'initialization' }
AgentProjectPackages >> initialize [
	super initialize.
	verdicts := Dictionary new
]

{ #category : 'testing' }
AgentProjectPackages >> isDistribution: aPackage [
	"Whether aPackage came with GT or Pharo; see the class comment"
	^ [ (self gtPackageNames includes: aPackage name asString) or: [ self comesWithPharo: aPackage ] ]
		on: Error
		do: [ :error | false ]
]

{ #category : 'testing' }
AgentProjectPackages >> isProject: aPackage [
	"Whether aPackage is project code. No package is not."
	aPackage ifNil: [ ^ false ].
	^ verdicts at: aPackage name asString ifAbsentPut: [ (self isDistribution: aPackage) not ]
]

{ #category : 'accessing' }
AgentProjectPackages >> rememberedNames [
	"The names of the packages already answered for"
	^ verdicts keys
]
