"
Writes a short map of the code of some packages, for an agent to read before anything else: `(AgentCodeMap forPackages: #('VitifyCode-AgentApi')) text`.

- One heading per package, packages sorted by name.
- One line per class, classes sorted by name: `Name < Superclass: the first sentence of the class comment`.
- Under it, its selectors, sorted: a `class:` line, then an `inst:` line. A side with no method has no line.
- Classes of other packages that the package extends come after its own classes, as `Name (extension)`.
- No line is longer than `AgentCodeMap maxLineSize`: a long comment is cut with `...`, a long list of selectors ends with `... (+N)`.

The text depends on the code only (no date, no commit, no path), so the same code always gives the same text and a committed copy can be compared with a fresh one. A package that is not in the image gets a line saying so, not an error.
"
Class {
	#name : 'AgentCodeMap',
	#superclass : 'Object',
	#instVars : [
		'packageNames'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentCodeMap class >> forPackages: aCollectionOfNames [
	"A map of the packages with these names, in the order of their names"
	^ self new setPackageNames: aCollectionOfNames
]

{ #category : 'accessing' }
AgentCodeMap class >> maxLineSize [
	"Characters. Longer comments and longer lists of selectors are cut."
	^ 200
]

{ #category : 'private' }
AgentCodeMap >> classLineFor: aClass [
	| start |
	start := aClass name, ' < ', (aClass superclass ifNil: [ 'nil' ] ifNotNil: [ :superclass | superclass name ]), ': '.
	^ start, (self cut: (self summaryOf: aClass) to: self class maxLineSize - start size)
]

{ #category : 'private' }
AgentCodeMap >> cut: aString to: anInteger [
	"aString if it fits in anInteger characters, else its start, cut at a space, and three dots"
	| kept lastSpace |
	aString size <= anInteger ifTrue: [ ^ aString ].
	kept := aString first: (anInteger - 3 max: 0).
	lastSpace := kept lastIndexOf: Character space.
	lastSpace > 0 ifTrue: [ kept := kept first: lastSpace - 1 ].
	^ kept, '...'
]

{ #category : 'private' }
AgentCodeMap >> extensionsOf: aPackage [
	"The classes of other packages that aPackage adds methods to, sorted by name, each with these methods"
	| byClass |
	byClass := Dictionary new.
	aPackage extensionMethods do: [ :each |
		(byClass at: each methodClass instanceSide ifAbsentPut: [ OrderedCollection new ]) add: each ].
	^ byClass associations sorted: [ :a :b | a key name <= b key name ]
]

{ #category : 'private' }
AgentCodeMap >> headingFor: aPackage [
	| classes extended |
	classes := aPackage definedClasses size.
	extended := (self extensionsOf: aPackage) size.
	^ String streamContents: [ :stream |
		stream nextPutAll: '## '; nextPutAll: aPackage name; nextPutAll: ' ('; print: classes;
			nextPutAll: (classes = 1 ifTrue: [ ' class' ] ifFalse: [ ' classes' ]).
		extended > 0 ifTrue: [ stream nextPutAll: ', '; print: extended; nextPutAll: ' extended' ].
		stream nextPut: $) ]
]

{ #category : 'private' }
AgentCodeMap >> ownMethodsOf: aBehavior [
	"The methods of aBehavior that belong to its own package"
	^ aBehavior methods reject: [ :each | each isExtension ]
]

{ #category : 'private' }
AgentCodeMap >> selectorLine: aLabel for: someMethods [
	"'  inst: a b c', as many sorted selectors as fit in a line, then how many are left out"
	| selectors line |
	selectors := AgentResult sortedLines: (someMethods collect: [ :each | each selector ]).
	line := '  ', aLabel, ':'.
	selectors doWithIndex: [ :each :index |
		| rest |
		rest := selectors size - index.
		line size + 1 + each size + (rest > 0 ifTrue: [ 12 ] ifFalse: [ 0 ]) > self class maxLineSize
			ifTrue: [ ^ line, ' ... (+', (rest + 1) printString, ')' ].
		line := line, ' ', each ].
	^ line
]

{ #category : 'private' }
AgentCodeMap >> setPackageNames: aCollectionOfNames [
	packageNames := AgentResult sortedLines: aCollectionOfNames asSet
]

{ #category : 'private' }
AgentCodeMap >> summaryOf: aClass [
	"The first sentence of the first line of the class comment"
	| comment line end |
	comment := aClass comment ifNil: [ '' ].
	line := comment lines detect: [ :each | each trimBoth notEmpty ] ifNone: [ ^ '(no comment)' ].
	line := line trimBoth.
	end := line indexOfSubCollection: '. '.
	^ end > 0 ifTrue: [ line first: end ] ifFalse: [ line ]
]

{ #category : 'accessing' }
AgentCodeMap >> text [
	"The map: a title, two lines of legend, then the packages. Lines end with a line feed."
	^ String streamContents: [ :stream |
		stream
			nextPutAll: '# Code map'; lf; lf;
			nextPutAll: '(Generated from the code by `AgentCodeMap`. Do not edit by hand.)'; lf;
			nextPutAll: '(Per class: name < superclass: start of its comment; then its selectors, class side and instance side.)'; lf.
		packageNames do: [ :each | self writePackageNamed: each on: stream ] ]
]

{ #category : 'private' }
AgentCodeMap >> writeMethods: someMethods on: aStream [
	"The class side line, then the instance side line; nothing for a side without methods"
	| classSide instanceSide |
	classSide := someMethods select: [ :each | each methodClass isClassSide ].
	instanceSide := someMethods reject: [ :each | each methodClass isClassSide ].
	classSide ifNotEmpty: [ aStream nextPutAll: (self selectorLine: 'class' for: classSide); lf ].
	instanceSide ifNotEmpty: [ aStream nextPutAll: (self selectorLine: 'inst' for: instanceSide); lf ]
]

{ #category : 'private' }
AgentCodeMap >> writePackageNamed: aName on: aStream [
	| package classes |
	aStream lf.
	package := PackageOrganizer default packageNamed: aName ifAbsent: [ nil ].
	package ifNil: [
		aStream nextPutAll: '## '; nextPutAll: aName; lf; lf; nextPutAll: '(no such package in the image)'; lf.
		^ self ].
	aStream nextPutAll: (self headingFor: package); lf.
	classes := package definedClasses asArray sorted: [ :a :b | a name <= b name ].
	(classes isEmpty and: [ package extensionMethods isEmpty ]) ifFalse: [ aStream lf ].
	classes do: [ :each |
		aStream nextPutAll: (self classLineFor: each); lf.
		self writeMethods: (self ownMethodsOf: each classSide), (self ownMethodsOf: each instanceSide) on: aStream ].
	(self extensionsOf: package) do: [ :each |
		aStream nextPutAll: each key name; nextPutAll: ' (extension)'; lf.
		self writeMethods: each value on: aStream ]
]
