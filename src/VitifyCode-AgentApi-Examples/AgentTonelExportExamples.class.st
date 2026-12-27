"
What `AgentTonelExport` writes: the Tonel file of one class, from the code in the image, so that the files an agent reads are never behind the image.

Every example exports into a temporary directory that is removed afterwards, never into the `src/` of a repository, and changes code only in the scratch class and package of `AgentFixture withScratchExamplesDo:`.
"
Class {
	#name : 'AgentTonelExportExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentTonelExportExamples >> compileThroughApiRewritesTonelFile [
	"A method compiled through `AgentApi` is in the class's file right away, on either side, and the compile's answer is what it was"
	<gtExample>
	| contents |
	contents := self withTemporaryDirectoryDo: [ :directory |
		AgentFixture withScratchExamplesDo: [ :scratch |
			| results file |
			results := AgentTonelExport withDirectory: directory do: [
				{ AgentApi new compile: 'viaApi
	^ 7' in: scratch name category: 'accessing'.
				AgentApi new compile: 'viaApiOnClassSide
	^ 8' in: scratch name, ' class' category: 'accessing' } ].
			self assert: results first text equals: 'compiled AgentFixtureScratchExamples>>viaApi (accessing)'.
			self assert: results last isError not.
			file := directory resolveString: self scratchFilePath.
			self assert: file exists.
			file contents ] ].
	self assert: (contents includesSubstring: 'AgentFixtureScratchExamples >> viaApi [').
	self assert: (contents includesSubstring: 'AgentFixtureScratchExamples class >> viaApiOnClassSide [').
	^ contents
]

{ #category : 'examples' }
AgentTonelExportExamples >> compiledMethodAppearsInTonelFile [
	"A method compiled into a class is in the class's file after the export"
	<gtExample>
	| contents |
	contents := self withTemporaryDirectoryDo: [ :directory |
		AgentFixture withScratchExamplesDo: [ :scratch |
			| result file |
			scratch compile: 'added
	^ 42' classified: 'accessing'.
			result := (AgentTonelExport new directory: directory) exportClassNamed: scratch name.
			self assert: result isError not.
			self assert: result text equals: 'exported ', self scratchFilePath.
			file := directory resolveString: self scratchFilePath.
			self assert: file exists.
			file contents ] ].
	self assert: (contents includesSubstring: '#name : ''AgentFixtureScratchExamples''').
	self assert: (contents includesSubstring: '{ #category : ''accessing'' }').
	self assert: (contents includesSubstring: 'AgentFixtureScratchExamples >> added [').
	self assert: (contents includesSubstring: '^ 42').
	^ contents
]

{ #category : 'examples' }
AgentTonelExportExamples >> directoryCanBeSetForABlock [
	"Inside withDirectory:do: every exporter writes there; after it, the default is back"
	<gtExample>
	| results |
	results := self withTemporaryDirectoryDo: [ :directory |
		AgentFixture withScratchExamplesDo: [ :scratch |
			| inside outside |
			inside := AgentTonelExport withDirectory: directory do: [ AgentTonelExport new exportClassNamed: scratch name ].
			self assert: (directory resolveString: self scratchFilePath) exists.
			outside := AgentTonelExport new exportClassNamed: scratch name.
			{ inside. outside } ] ].
	self assert: results first isError not.
	self assert: results last isError.
	^ results
]

{ #category : 'examples' }
AgentTonelExportExamples >> emptyExtensionFileIsRemoved [
	"When a package no longer adds any method to a class, the extension file goes"
	<gtExample>
	| result |
	result := self withTemporaryDirectoryDo: [ :directory |
		AgentFixture withScratchExamplesDo: [ :scratch |
			| export file |
			export := AgentTonelExport new directory: directory.
			file := directory / AgentFixture scratchPackageName / 'AgentFixtureShape.extension.st'.
			[ AgentFixtureShape compile: 'scratchExtension ^ 1' classified: '*', AgentFixture scratchPackageName.
			export exportClassNamed: #AgentFixtureShape package: AgentFixture scratchPackageName.
			self assert: file exists ]
				ensure: [ AgentFixtureShape removeSelector: #scratchExtension ].
			result := export exportClassNamed: #AgentFixtureShape package: AgentFixture scratchPackageName.
			self assert: file exists not.
			result ] ].
	self assert: result isError not.
	self assert: result text equals: 'removed ', AgentFixture scratchPackageName, '/AgentFixtureShape.extension.st'.
	^ result
]

{ #category : 'examples' }
AgentTonelExportExamples >> exportTouchesOnlyChangedClass [
	"Exporting one class writes its file and nothing else, and writes nothing when the file is already right"
	<gtExample>
	| names |
	names := self withTemporaryDirectoryDo: [ :directory |
		| export first again |
		export := AgentTonelExport new directory: directory.
		first := export exportClassNamed: #AgentFixtureCircle.
		self assert: first text equals: 'exported VitifyCode-AgentApi-Fixtures/AgentFixtureCircle.class.st'.
		again := export exportClassNamed: #AgentFixtureCircle.
		self assert: again text equals: 'unchanged VitifyCode-AgentApi-Fixtures/AgentFixtureCircle.class.st'.
		self assert: directory children size equals: 1.
		((directory / 'VitifyCode-AgentApi-Fixtures') children collect: [ :each | each basename ]) sorted asArray ].
	self assert: names equals: #('AgentFixtureCircle.class.st' 'package.st').
	^ names
]

{ #category : 'examples' }
AgentTonelExportExamples >> exportedFileIsTheTonelOfTheClass [
	"For a class nobody extends, the file is what Tonel itself writes for the class"
	<gtExample>
	| contents |
	contents := self withTemporaryDirectoryDo: [ :directory |
		(AgentTonelExport new directory: directory) exportClassNamed: #AgentFixtureSquare.
		(directory / 'VitifyCode-AgentApi-Fixtures' / 'AgentFixtureSquare.class.st') contents ].
	self assert: contents equals: (TonelWriter sourceCodeOf: AgentFixtureSquare).
	self assert: (contents includesSubstring: 'AgentFixtureSquare class >> side: aNumber [').
	^ contents
]

{ #category : 'examples' }
AgentTonelExportExamples >> extensionGoesToItsOwnFile [
	"A method a package adds to a class of another package is written to that package's extension file, not to the class's file"
	<gtExample>
	| contents |
	contents := self withTemporaryDirectoryDo: [ :directory |
		AgentFixture withScratchExamplesDo: [ :scratch |
			| export |
			export := AgentTonelExport new directory: directory.
			[ AgentFixtureShape compile: 'scratchExtension ^ 1' classified: '*', AgentFixture scratchPackageName.
			export exportClassNamed: #AgentFixtureShape.
			export exportClassNamed: #AgentFixtureShape package: AgentFixture scratchPackageName.
			{ (directory / 'VitifyCode-AgentApi-Fixtures' / 'AgentFixtureShape.class.st') contents.
			(directory / AgentFixture scratchPackageName / 'AgentFixtureShape.extension.st') contents } ]
				ensure: [ AgentFixtureShape removeSelector: #scratchExtension ] ] ].
	self assert: (contents first includesSubstring: 'scratchExtension') not.
	self assert: (contents first includesSubstring: 'AgentFixtureShape >> describe [').
	self assert: (contents last beginsWith: 'Extension { #name : ''AgentFixtureShape'' }').
	self assert: (contents last includesSubstring: 'AgentFixtureShape >> scratchExtension [').
	self assert: (AgentFixtureShape includesSelector: #scratchExtension) not.
	^ contents
]

{ #category : 'examples' }
AgentTonelExportExamples >> failedCompileWritesNoFile [
	"A compile that is refused changes nothing in the image, so nothing is written"
	<gtExample>
	| result |
	result := self withTemporaryDirectoryDo: [ :directory |
		AgentFixture withScratchExamplesDo: [ :scratch |
			| answer |
			answer := AgentTonelExport withDirectory: directory do: [
				AgentApi new compile: 'broken ^ (' in: scratch name category: 'accessing' ].
			self assert: directory children isEmpty.
			answer ] ].
	self assert: result isError.
	^ result
]

{ #category : 'examples' }
AgentTonelExportExamples >> removedMethodLeavesFile [
	"A method removed from a class is no longer in the class's file after the export"
	<gtExample>
	| contents |
	contents := self withTemporaryDirectoryDo: [ :directory |
		AgentFixture withScratchExamplesDo: [ :scratch |
			| export file before |
			export := AgentTonelExport new directory: directory.
			file := directory resolveString: self scratchFilePath.
			export exportClassNamed: scratch name.
			before := file contents.
			self assert: (before includesSubstring: 'AgentFixtureScratchExamples >> redExample [').
			scratch removeSelector: #redExample.
			self assert: (export exportClassNamed: scratch name) text equals: 'exported ', self scratchFilePath.
			file contents ] ].
	self assert: (contents includesSubstring: 'redExample') not.
	self assert: (contents includesSubstring: 'AgentFixtureScratchExamples >> greenExample [').
	^ contents
]

{ #category : 'private' }
AgentTonelExportExamples >> scratchFilePath [
	"Where the scratch class's file is, from the directory that holds the packages"
	^ AgentFixture scratchPackageName, '/', AgentFixture scratchClassName, '.class.st'
]

{ #category : 'examples' }
AgentTonelExportExamples >> unknownClassIsAnAnswer [
	<gtExample>
	| result |
	result := self withTemporaryDirectoryDo: [ :directory |
		| answer |
		answer := (AgentTonelExport new directory: directory) exportClassNamed: #NoSuchClassAtAll.
		self assert: directory children isEmpty.
		answer ].
	self assert: result isError.
	self assert: result text equals: 'no class named NoSuchClassAtAll: nothing exported'.
	^ result
]

{ #category : 'examples' }
AgentTonelExportExamples >> unregisteredPackageIsAnAnswer [
	"Without a directory, the files go to the repository that holds the package. A package no repository holds gets an answer, not an error."
	<gtExample>
	| result |
	result := AgentFixture withScratchExamplesDo: [ :scratch |
		AgentTonelExport new exportClassNamed: scratch name ].
	self assert: result isError.
	self assert: result text equals: 'no registered repository holds package ', AgentFixture scratchPackageName, ': nothing exported'.
	^ result
]

{ #category : 'private' }
AgentTonelExportExamples >> withTemporaryDirectoryDo: aBlock [
	"Evaluate aBlock with a new empty directory, removed afterwards whatever happens"
	| directory |
	directory := (FileLocator temp / ('agent-tonel-export-', UUID new asString)) asFileReference.
	directory ensureCreateDirectory.
	^ [ aBlock value: directory ] ensure: [ directory ensureDeleteAll ]
]
