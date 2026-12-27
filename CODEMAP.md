# Code map

(Generated from the code by `AgentCodeMap`. Do not edit by hand.)
(Per class: name < superclass: start of its comment; then its selectors, class side and instance side.)

## BaselineOfMyGtMcp (1 class)

BaselineOfMyGtMcp < BaselineOf: (no comment)
  class: loadLepiter
  inst: baseline:

## Claude-MCP (10 classes, 1 extended)

ClaudeGtLMcpServer < GtLMcpServer: The MCP server behind `ClaudeMcpServer`.
  inst: clearErrors handleToolsCall: listenOnAllInterfaces listenOnLoopbackOnly listensOnLoopbackOnly start
ClaudeGtLMcpServerTest < TestCase: (no comment)
  inst: assertRespondsWithin2Seconds:status: callTool:arguments: setUp tearDown testFailingToolAnswersAnIsErrorResult testGetAnswers405AndCloses testHeadAnswers405AndCloses ... (+3)
ClaudeMcpHomeSection < GtHomeMultiCardSection: (no comment)
  inst: defaultPriority sectionTitle serverStatusCard
ClaudeMcpServer < Object: An MCP (Model Context Protocol) server that exposes Glamorous Toolkit capabilities as tools for Claude and other LLM clients.
  class: default initialize resetDefault startOnPort:
  inst: acpServerEntry addAddSnippetTool addAllTools addDefineClassTool addDefineMethodTool addEvaluateTool addGetExamplesTool addGetImplementorsTool addGetMethodSourceTool ... (+33)
ClaudeMcpServerBindingTest < TestCase: The server executes whatever it is sent, so who can reach its port is the only protection.
  inst: canConnectTo: otherAddressOfThisMachine setUp tearDown testAllInterfacesIsOptIn testChoiceSurvivesRestart testListensOnLoopbackByDefault testLoopbackOnlyCanBeChosenAgain ... (+2)
ClaudeMcpServerExamples < Object: (no comment)
  inst: exampleEnsureRunningIsIdempotent exampleEnsureRunningStartsStoppedServer exampleIsNotRunningWhenNew exampleIsRunningWhenStarted
ClaudeMcpServerStarted < Announcement: (no comment)
ClaudeMcpServerStopped < Announcement: (no comment)
ClaudeMcpTextResult < GtLWrappedObjectModel: The result of a `ClaudeMcpTextTool`: serializes for an MCP response as a single text content item holding the result string.
  inst: serializeForMCPResponseOutput
ClaudeMcpTextTool < GtLFunctionTool: A `GtLFunctionTool` whose result reaches the MCP client as plain text: the string its block answers, as is.
  inst: resultObjectFromDomainObject:
GtHome (extension)
  inst: claudeMcpServerSection

## MyGtMcp (0 classes)

## VitifyCode-AgentApi (4 classes)

AgentApi < Object: The one object an agent's script talks to: ten selectors, each answering an `AgentResult`.
  inst: classSummaryOf: compile:in:category: contextFor:depth: diffSinceBaseline examplesFor: implementorsOf: referencesTo: runExample:in: runExamplesIn: sendersOf:limit:
AgentCodeMap < Object: Writes a short map of the code of some packages, for an agent to read before anything else: `(AgentCodeMap forPackages: #('VitifyCode-AgentApi')) text`.
  class: forPackages: maxLineSize
  inst: classLineFor: cut:to: extensionsOf: headingFor: ownMethodsOf: selectorLine:for: setPackageNames: summaryOf: text writeMethods:on: writePackageNamed:on:
AgentErrorSummary < Object: Turns an exception or a failed example into a short text an agent can act on: what failed, where in our code, and what to look at.
  class: fromExampleResult: fromException:
  inst: asAgentText setSource:
AgentResult < Object: What every `AgentApi` call answers, and what the agent reads: a text, whether it is an error, and whether it was cut.
  class: error: maxTextSize notImplemented: sortedLines: text: truncationMark
  inst: beError initialize isError printOn: setText: text truncated

## VitifyCode-AgentApi-Examples (5 classes)

AgentApiExamples < Object: One example per `AgentApi` selector.
  inst: apiHasTenSelectors assertShell:selector: classSummaryOfIsAShell compileInCategoryIsAShell contextForDepthIsAShell diffSinceBaselineIsAShell examplesForIsAShell ... (+5)
AgentCodeMapExamples < Object: What `AgentCodeMap` writes for a list of packages: one line per class, its selectors under it, the same text every time.
  inst: classLinesOf: fixtureMapText mapHasOneLinePerClass mapIsDeterministic mapIsShortForTheFixture mapListsExtensions mapListsSelectors mapNamesThePackage unknownPackageIsALineNotAnError
AgentErrorSummaryExamples < Object: The seam for turning an exception or a failed example into a short text an agent can act on.
  inst: fromExampleResultIsAShell fromExceptionIsAShell
AgentFixtureExamples < Object: Pins the facts of the fixture in `VitifyCode-AgentApi-Fixtures`: the other examples assert on them, so they must not drift.
  inst: fixtureHasKnownImplementors fixtureHasKnownSenders fixtureHasOneErroringExample fixtureHasOneGreenExample fixtureHasOneRedExample fixtureHasSixClasses sampleCanvasAddsUp ... (+1)
AgentResultExamples < Object: What every `AgentApi` call answers: text, whether it is an error, whether it was cut.
  inst: errorIsFlagged notImplementedNamesTheSelector shortTextIsKeptWhole sortedListIsDeterministic textIsCappedAtLimit truncatedFlagIsSet

## VitifyCode-AgentApi-Fixtures (6 classes)

AgentFixture < Object: The entry point of the fixture: a tiny domain with known facts, for examples of code lookups and example runs to assert on.
  class: classNames implementorsOf: knownImplementorsOfArea knownSendersOfArea scratchClassName scratchPackageName sendersOf: withScratchExamplesDo:
AgentFixtureCanvas < Object: Holds shapes.
  class: sample
  inst: add: initialize largest shapes totalArea
AgentFixtureCircle < AgentFixtureShape: A circle.
  class: radius:
  inst: area name radius:
AgentFixtureReport < Object: Prints a canvas.
  inst: summaryOf:
AgentFixtureShape < Object: The abstract shape of the fixture domain.
  inst: area describe name
AgentFixtureSquare < AgentFixtureShape: A square.
  class: side:
  inst: area name side:
