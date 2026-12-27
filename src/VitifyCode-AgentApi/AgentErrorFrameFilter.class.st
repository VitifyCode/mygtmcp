"
Reads the stack of an exception and keeps the frames of our own code: the project frames. The others, the system frames, are counted.

The definition of a project frame is in `isProjectMethod:`, and of the base distribution in `isBasePackage:`. Neither asks Iceberg, so the answer is the same whether or not a repository is registered.

`readFrom: aContext` walks the senders of a context, innermost first. It must be sent while the exception is being handled. After it, `frames` holds at most `maxFrames:` labels such as `AgentFixtureCanvas>>totalArea` or `[] in AgentFixtureCanvas>>totalArea`, `systemFrameCount` the system frames passed, and `omittedProjectFrameCount` the project frames beyond the limit.

The walk stops at a DoIt, the script an agent sent to `evaluate`: the frames below it belong to whatever ran the script, not to the error. With `lastMethod:` it also stops at that method, which is how the stack of an example ends at the example.
"
Class {
	#name : 'AgentErrorFrameFilter',
	#superclass : 'Object',
	#instVars : [
		'maxFrames',
		'frames',
		'systemFrameCount',
		'omittedProjectFrameCount',
		'lastMethod',
		'gtPackageNames',
		'baseVerdicts'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'accessing' }
AgentErrorFrameFilter class >> gtRootBaselineNames [
	"The baselines a GT distribution is loaded from. What they reach is GT's own code."
	^ #(#BaselineOfGToolkit #BaselineOfGToolkitPrerequisites #BaselineOfGToolkitForPharo9)
]

{ #category : 'private' }
AgentErrorFrameFilter >> comesWithPharo: aPackage [
	"Only the code of the Pharo image GT is built on has its source in the .sources file (index 1); everything loaded later, GT included, is in the .changes file"
	^ aPackage methods anySatisfy: [ :each |
		(SourceFiles fileIndexFromSourcePointer: each sourcePointer) = 1 ]
]

{ #category : 'private' }
AgentErrorFrameFilter >> computeGtPackageNames [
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

{ #category : 'accessing' }
AgentErrorFrameFilter >> frames [
	"The labels of the project frames kept, innermost first"
	^ frames asArray
]

{ #category : 'private' }
AgentErrorFrameFilter >> gtPackageNames [
	^ gtPackageNames ifNil: [ gtPackageNames := self computeGtPackageNames ]
]

{ #category : 'initialization' }
AgentErrorFrameFilter >> initialize [
	super initialize.
	maxFrames := 5.
	frames := OrderedCollection new.
	systemFrameCount := 0.
	omittedProjectFrameCount := 0.
	baseVerdicts := Dictionary new
]

{ #category : 'testing' }
AgentErrorFrameFilter >> isBasePackage: aPackage [
	"A package is part of the base distribution when it comes with the Pharo image GT is built on (see comesWithPharo:), or when one of GT's root baselines reaches it, directly or through other baselines (see computeGtPackageNames). A library a project loads on top of GT is not base."
	^ baseVerdicts at: aPackage name asString ifAbsentPut: [
		[ (self gtPackageNames includes: aPackage name asString) or: [ self comesWithPharo: aPackage ] ]
			on: Error
			do: [ :error | false ] ]
]

{ #category : 'private' }
AgentErrorFrameFilter >> isLast: aContext method: aCompiledMethod [
	"The walk ends after the frame of a DoIt, and after the frame of lastMethod when one was given"
	aContext isBlockContext ifTrue: [ ^ false ].
	aCompiledMethod isDoIt ifTrue: [ ^ true ].
	^ lastMethod notNil and: [
		aCompiledMethod selector = lastMethod selector
			and: [ aCompiledMethod methodClass == lastMethod methodClass ] ]
]

{ #category : 'testing' }
AgentErrorFrameFilter >> isProjectMethod: aCompiledMethod [
	"A project frame is a frame whose method is in a package that is not part of the base Pharo/GT distribution (see isBasePackage:). A method without a package, such as the DoIt of a script, is project code too. Iceberg is not asked: a project loaded without it, or forgotten by it, keeps its frames."
	| package |
	package := [ aCompiledMethod package ] on: Error do: [ :error | nil ].
	^ package isNil or: [ (self isBasePackage: package) not ]
]

{ #category : 'private' }
AgentErrorFrameFilter >> labelOf: aContext method: aCompiledMethod [
	| label |
	label := aCompiledMethod isDoIt
		ifTrue: [ 'DoIt' ]
		ifFalse: [ (self nameOfClass: aCompiledMethod methodClass) , '>>' , aCompiledMethod selector ].
	^ aContext isBlockContext
		ifTrue: [ '[] in ' , label ]
		ifFalse: [ label ]
]

{ #category : 'accessing' }
AgentErrorFrameFilter >> lastMethod: aCompiledMethodOrNil [
	"The method to stop the walk at, such as the example that was run; nil for none"
	lastMethod := aCompiledMethodOrNil
]

{ #category : 'accessing' }
AgentErrorFrameFilter >> maxFrames: anInteger [
	"How many project frames to keep; the default is five"
	maxFrames := anInteger
]

{ #category : 'accessing' }
AgentErrorFrameFilter >> nameOfClass: aClass [
	"A class removed since the error still names itself, without the mark of an obsolete class"
	| name |
	name := aClass name asString.
	^ (name beginsWith: 'AnObsolete')
		ifTrue: [ name allButFirst: 'AnObsolete' size ]
		ifFalse: [ name ]
]

{ #category : 'accessing' }
AgentErrorFrameFilter >> omittedProjectFrameCount [
	"Project frames passed after maxFrames were kept"
	^ omittedProjectFrameCount
]

{ #category : 'reading' }
AgentErrorFrameFilter >> readFrom: aContext [
	"Walk aContext and its senders, innermost first, down to the first DoIt, to lastMethod or to the bottom of the stack"
	| context walked |
	context := aContext.
	walked := 0.
	[ [ context notNil and: [ walked < 5000 ] ] whileTrue: [ | method |
		walked := walked + 1.
		method := context homeMethod.
		(self isProjectMethod: method)
			ifTrue: [
				frames size < maxFrames
					ifTrue: [ frames add: (self labelOf: context method: method) ]
					ifFalse: [ omittedProjectFrameCount := omittedProjectFrameCount + 1 ] ]
			ifFalse: [ systemFrameCount := systemFrameCount + 1 ].
		context := (self isLast: context method: method)
			ifTrue: [ nil ]
			ifFalse: [ context sender ] ] ]
		on: Error
		do: [ :error | "a stack that cannot be read further: keep what was read" ]
]

{ #category : 'accessing' }
AgentErrorFrameFilter >> systemFrameCount [
	"System frames passed"
	^ systemFrameCount
]
