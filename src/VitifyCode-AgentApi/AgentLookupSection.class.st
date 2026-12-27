"
One titled part of a context pack (`AgentLookupPack`): a title and the text under it.

It is written as a line `== title ==` followed by the text. A section whose text is empty is not written at all.
"
Class {
	#name : 'AgentLookupSection',
	#superclass : 'Object',
	#instVars : [
		'title',
		'text'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentLookupSection class >> titled: aTitle text: aString [
	"A section with that title and that text under it"
	^ self new setTitle: aTitle text: aString
]

{ #category : 'private' }
AgentLookupSection >> setTitle: aTitle text: aString [
	title := aTitle.
	text := aString
]

{ #category : 'accessing' }
AgentLookupSection >> text [
	"What is written under the title"
	^ text
]

{ #category : 'accessing' }
AgentLookupSection >> title [
	"What the section is called in the pack"
	^ title
]

{ #category : 'writing' }
AgentLookupSection >> writeOn: aStream [
	"The title line and the text, each on a new line; nothing when there is no text"
	self text isEmpty ifTrue: [ ^ self ].
	aStream lf; nextPutAll: '== '; nextPutAll: title; nextPutAll: ' =='; lf; nextPutAll: self text
]
