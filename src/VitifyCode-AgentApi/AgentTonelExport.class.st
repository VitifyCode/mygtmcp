"
Writes the Tonel file of one class from the code in the image, so the files under `src/` are never behind the image: `AgentTonelExport new exportClassNamed: #AgentFixtureCircle`.

- `exportClassNamed:` rewrites `<package>/<Class>.class.st` (`.trait.st` for a trait) with the class definition and the methods of the class's own package, as Iceberg writes it on commit. Hand-written files whose methods are not in Tonel's order are reordered by the first export.
- `exportClassNamed:package:` does the same for a package that only adds methods to the class: it rewrites `<package>/<Class>.extension.st`, and removes that file when the package adds no method any more.
- `exportMethod:` exports the file a compiled method lives in: the class's own file, or the extension file of the method's package.

Where the files go: the directory given with `directory:`, else the one set for a block with `AgentTonelExport withDirectory:do:`, else the source directory of the Iceberg repository that holds the package. Examples use the first two, so they never write into a repository.

Every call answers an `AgentResult`: `exported <path>`, `unchanged <path>` when the file was already right (it is not rewritten), `removed <path>`, or an error that ends with `nothing exported`: an unknown class or package, or a package that no registered repository holds. One call touches one file, plus `package.st` when the package's folder is new.

The directory set for a block is one value for the whole image, not per process: it is for examples and tests.
"
Class {
	#name : 'AgentTonelExport',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#classInstVars : [
		'directoryForBlock'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'accessing' }
AgentTonelExport class >> directoryForBlock [
	"The directory set by withDirectory:do: while its block runs, else nil"
	^ directoryForBlock
]

{ #category : 'accessing' }
AgentTonelExport class >> withDirectory: aFileReference do: aBlock [
	"While aBlock runs, every exporter without a directory of its own writes under aFileReference"
	| previous |
	previous := directoryForBlock.
	directoryForBlock := aFileReference.
	^ aBlock ensure: [ directoryForBlock := previous ]
]

{ #category : 'private' }
AgentTonelExport >> classNamed: aName [
	"The class or trait called aName ('Name class' is taken as Name), or nil"
	| name global |
	name := aName asString trimBoth.
	(name endsWith: ' class') ifTrue: [ name := (name allButLast: 6) trimBoth ].
	global := Smalltalk globals at: name asSymbol ifAbsent: [ ^ nil ].
	^ (global isClass or: [ global isTrait ]) ifTrue: [ global ] ifFalse: [ nil ]
]

{ #category : 'accessing' }
AgentTonelExport >> directory: aFileReference [
	"Write under aFileReference, the directory that holds one folder per package, instead of the repository's"
	directory := aFileReference
]

{ #category : 'exporting' }
AgentTonelExport >> exportClassNamed: aClassName [
	"Rewrite the file of the class, in the folder of its own package"
	| class |
	class := self classNamed: aClassName.
	class ifNil: [ ^ self nothingExported: 'no class named ', aClassName asString ].
	^ self exportClassNamed: aClassName package: class package name
]

{ #category : 'exporting' }
AgentTonelExport >> exportClassNamed: aClassName package: aPackageName [
	"Rewrite the file that the package has for the class: the class file when it defines the class, else the extension file"
	| class package target |
	class := self classNamed: aClassName.
	class ifNil: [ ^ self nothingExported: 'no class named ', aClassName asString ].
	package := PackageOrganizer default packageNamed: aPackageName asString ifAbsent: [ nil ].
	package ifNil: [ ^ self nothingExported: 'no package named ', aPackageName asString ].
	^ [ target := self sourceDirectoryFor: package name.
		target ifNil: [ ^ self nothingExported: 'no registered repository holds package ', package name ].
		class package == package
			ifTrue: [ self writeClass: class in: target / package name ]
			ifFalse: [ self writeExtensionsOf: class by: package in: target / package name ] ]
		on: Error
		do: [ :error | error return: (self nothingExported: 'export of ', class name, ' failed with ', error description) ]
]

{ #category : 'exporting' }
AgentTonelExport >> exportMethod: aCompiledMethod [
	"Rewrite the file the method lives in: its class's file, or the extension file of its package"
	^ self
		exportClassNamed: aCompiledMethod methodClass instanceSide name
		package: aCompiledMethod package name
]

{ #category : 'private' }
AgentTonelExport >> methodsOf: aClass select: aBlock [
	"The method definitions of both sides of aClass, for the methods aBlock accepts"
	^ (aClass instanceSide localMethods, aClass classSide localMethods)
		select: aBlock
		thenCollect: [ :each | each asRingDefinition asMCMethodDefinition ]
]

{ #category : 'private' }
AgentTonelExport >> nothingExported: aReason [
	^ AgentResult error: aReason, ': nothing exported'
]

{ #category : 'private' }
AgentTonelExport >> sourceDirectoryFor: aPackageName [
	"The directory that holds the package's folder: the one given, the one set for a block, or the source directory of the registered Iceberg repository that holds the package. Nil when there is none."
	| repository |
	directory ifNotNil: [ ^ directory ].
	self class directoryForBlock ifNotNil: [ :given | ^ given ].
	repository := IceRepository registry
		detect: [ :each | each includesPackageNamed: aPackageName ]
		ifNone: [ ^ nil ].
	repository isMissing ifTrue: [ ^ nil ].
	^ repository subdirectoryReference
]

{ #category : 'private' }
AgentTonelExport >> write: aText to: aFile [
	"Write the file unless it already holds aText; make the package's folder and its package.st when they are missing"
	| path manifest |
	path := aFile parent basename, '/', aFile basename.
	(aFile exists and: [ aFile contents = aText ]) ifTrue: [ ^ AgentResult text: 'unchanged ', path ].
	aFile parent ensureCreateDirectory.
	manifest := aFile parent / 'package.st'.
	manifest exists ifFalse: [
		manifest writeStreamDo: [ :stream |
			stream nextPutAll: 'Package { #name : '; print: aFile parent basename; nextPutAll: ' }'; lf ] ].
	aFile ensureDelete.
	aFile writeStreamDo: [ :stream | stream nextPutAll: aText ].
	^ AgentResult text: 'exported ', path
]

{ #category : 'private' }
AgentTonelExport >> writeClass: aClass in: aPackageDirectory [
	"The class definition and the methods of its own package, written by Tonel's own writer"
	| definition writer text |
	definition := aClass asClassDefinition.
	writer := TonelWriter new.
	writer snapshot: (MCSnapshot fromDefinitions: { definition }, (self methodsOf: aClass select: [ :each | each isExtension not ])).
	text := String streamContents: [ :stream | writer writeClass: definition on: stream ].
	^ self write: text to: aPackageDirectory / (writer fileNameFor: definition)
]

{ #category : 'private' }
AgentTonelExport >> writeExtensionsOf: aClass by: aPackage in: aPackageDirectory [
	"The methods aPackage adds to aClass, in the layout of TonelWriter>>writeExtensionMethods:className:, which can only write to its own file"
	| methods file writer text |
	methods := self methodsOf: aClass select: [ :each | each package == aPackage ].
	file := aPackageDirectory / (aClass name, '.extension.st').
	methods ifEmpty: [
		file exists ifFalse: [ ^ self nothingExported: aPackage name, ' adds no method to ', aClass name ].
		file delete.
		^ AgentResult text: 'removed ', aPackageDirectory basename, '/', file basename ].
	writer := TonelWriter new.
	text := String streamContents: [ :stream |
		stream << 'Extension ' << (writer toSTON: (Dictionary new at: #name put: aClass name asString; yourself)) << writer newLine.
		(methods sorted: [ :a :b | a selector < b selector or: [ a selector = b selector and: [ a classIsMeta ] ] ])
			do: [ :each | writer writeMethodDefinition: each on: stream ] ].
	^ self write: text to: file
]
