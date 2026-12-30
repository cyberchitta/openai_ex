# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

> Note: This changelog was retroactively created (by Claude 3.7 Sonnet using the git MCP plugin) in March 2025 and covers versions from 0.8.0 forward.
> Earlier versions do not have detailed change records.

## [0.10.2] - 2026-12-30

### Feat
- added 'background_options', 'image' and 'storage_routing' to responses endpoint (dc4b387)
- added 'image', 'reasoning', 'safety_identifier' and 'tools' to responses 'compact', and 'access_programs' to 'input_tokens' (dc4b387)
- added 'complexity', 'frame_count', 'frame_duration_ms', 'safety_identifier' and 'svg' to image generation and edits (dc4b387)
- added 'encrypted_edit_state', 'images', 'markup', 'moderation', 'previous_request_id' and 'store' to image edits; an edit without an uploaded 'image' is sent as json (dc4b387)
- added 'access_programs', 'expires_after', 'prompt_cache_options', 'review' and 'spend_control' to agent sessions, with 'events' and 'stream_options' on create and 'vault_ids' on update (dc4b387)
- added 'default_environment' and 'experimental' to agents (dc4b387)
- added 'prompt_cache_key' and 'prompt_cache_options' to decisions, 'safety_identifier' to conversations, and 'seed' and 'stream_options' to completions (dc4b387)
- added 'include' to the response input item and conversation item lists, 'name' to the container list, and 'metadata' to the agent session, vault and credential lists (dc4b387)

### Fixed
- the user guide's web search example handles the 'response.web_search_call.*' events that the api sends; it matched event names that never arrive (812d61e)

### Changed
- multipart maps are encoded at any depth, as 'k[sub][subsub]'; a nested map used to raise (dc4b387)
- updated the locked mint to 1.12.2, for a security advisory in mint 1.12.1 (cd32b82)
- moved the user guide, the orderbot notebooks and the sample batch file from 'gpt-4o-mini' to 'gpt-6-luna', before openai shuts down 'gpt-4o-mini' on 2027-01-14 (98ab7ab)
- noted in the user guide and the 'Audio.Speech' docs that openai's text-to-speech models shut down on 2027-01-06 (98ab7ab)

## [0.10.1] - 2026-12-24

### Fixed
- require finch 0.24, which closes a connection after a receive timeout; with finch 0.23 and mint 1.11 or later, a late reply could break the next request on that connection (e926c87)
- event streams with '\r\n' or '\r' line endings are parsed correctly; their 'event:' lines used to raise a MatchError, and a '\r\n' split across chunks could lose an event (6740191)
- streamed events are read line by line, so an 'id', 'retry' or comment line next to 'data' no longer drops the event or raises (b703572)

### Changed
- updated the locked mint to 1.12.1 and hpax to 1.1.1, for security advisories in mint 1.9.3 and hpax 1.0.4, and finch to 0.24.0 (5140e45)
- noted in the user guide and the 'FineTuning.Jobs' docs that openai shut down self-serve fine-tuning on 2026-12-15 (885f0a3)
- replaced the user guide's evals section with a note that openai shut down the evals api on 2026-11-30, and removed evals from the cleanup notebook (3b0f9ec)
- moved the image kino app to 'gpt-image-2.5-flare' at low quality, after openai shut down 'gpt-image-1' on 2026-10-23 (fb8fabc, 3582f91)
- bumped the livebook dev container image to 0.19.13, which includes security fixes (0835f83)

## [0.10.0] - 2026-10-07

### BREAKING
- removed 'Beta.Assistants' and 'Beta.Threads*', after openai shut down the assistants api on 2026-08-26 (323065b)
- multipart requests send non-file lists as repeated 'k[]' fields, which changes behaviour for anyone passing 'timestamp_granularities' (b392f90)

### Feat
- added the agents api (beta) under 'Beta.Agents', mirroring the python sdk's 'beta.agents' namespace (db98bf0)
- added the decisions endpoint and custom voice creation (936422a)
- added 'access_programs', 'comparison_response_id', 'cyber' and 'prewarm' to the responses endpoint (75f5850)
- multipart maps are encoded as 'k[sub]', and files gained 'expires_after' (538c91e)
- added 'include', 'languages', 'keywords', 'chunking_strategy', 'known_speaker_names' and 'known_speaker_references' to transcription (b392f90)

### Fixed
- credential headers are redacted on every error that carries the request, including timeouts and the azure 'api-key' (7b34bb0)
- inspecting the client struct no longer prints the token or headers (1896bd7)
- an empty response body returns nil instead of crashing (76d7059)

### Changed
- moved the user guide to the oldest non-deprecated model for each feature (d482a6b)
- the user guide deletes every resource it creates, and the cleanup notebook sweeps all resource types (fbb0831)
- bumped the livebook dev container image to 0.19.10 and kino to 0.19.1 (7c706d4)
- bumped the ci elixir matrix to 1.16 and 1.19; the lock requires 1.16 (1ce889b)

## [0.9.22] - 2026-08-12

### Feat
- added 'context_management' to responses endpoint (90653d4)
- added 'moderation' and 'prompt_cache_options' to responses endpoint (211cbf4)
- added 'moderation', 'prompt_cache_options' and 'safety_identifier' to chat completion endpoint (15ca99c)
- added missing request params across audio, images, batches, containers, vector stores and fine-tuning endpoints (a43875a)
- added 'cancel', 'compact' and 'input_tokens' to responses endpoint (6fdfe0b)
- added 'search' to vector stores endpoint (acc876f)

### Changed
- bumped dependencies, notably finch to 0.23 and mint to 1.9 (42bbabd)
- rewrote the user guide image section for the gpt image models, which return base64 rather than urls (2c34c9f)
- updated the image kino app for the gpt image models (47ee986)
- bumped livebook dev container image to 0.19.9 and kino to 0.19 (6c93df6)
- moved 'preferred_cli_env' to 'def cli', deprecated in elixir 1.19 (6c93df6)

## [0.9.21] - 2026-04-03

### Feat
- added 'prompt_cache_retention' to responses endpoint (0b397c7)

## [0.9.20] - 2026-03-17

### Fixed
- added tool_calls support to ChatMessage & fix string/atom key inconsistency (5b982fe)

### Changed
- Commented out Image.variation example in user guide (10274b5)

## [0.9.19] - 2026-02-19

### Feat
- added 'verbosity' param to chat completion endpoint (9330844)
- added 'prompt_cache_key' and 'prompt_cache_retention' and params to chat completion endpoint (54f7b66)

## [0.9.18] - 2025-10-12

### Feat
- added conversation param to responses endpoint (d6aa8fb)

## [0.9.17] - 2025-09-29

### Feat
- added Conversations endpoints (ea82703)

## [0.9.16] - 2025-09-11

### Fix
- fixed error logging on raise (67e12b7)

## [0.9.15] - 2025-09-11

### Feat
- added Evals endpoints (67e1df0)
- added stable VectorStores endpoint (2ce8408)

## [0.9.14] - 2025-08-21

### Feat
- added additional request parameter fields to Responses API (859158d)

## [0.9.13] - 2025-07-16

### BREAKING CHANGE: Stream errors now return OpenaiEx.Error structs instead of raw exceptions

### Feat
- added Containers and ContainerFiles APIs (49ec7c2)

### Refactor
- standardize error handling to return OpenaiEx.Error

### Build
- Updated `finch` from 0.19.0 to 0.20.0

## [0.9.12] - 2025-06-03

### Fix
- fix error masking during streaming (356769b)

## [0.9.11] - 2025-06-03

### Fix
- use api_timeout_error for SSE initial connection timeouts (6ec7d4c)
- updated image edit example with (now required) dummy filenames (6ec7d4c)

## [0.9.10] - 2025-05-15

### Fix
- handle non-JSON payloads in 3XX/4XX responses gracefully (4d7ca49)

## [0.9.9] - 2025-05-15

### Feat
- handle list-formatted errors from Gemini API (e1669f8)

## [0.9.8] - 2025-05-15

### Fixed
- handle non-JSON responses from 5xx errors (895666f)

## [0.9.7] - 2025-04-26

### Added
- update/sort image endpoint params (7fae56c)
- add support for multiple input images (e4f2489)

## [0.9.6] - 2025-04-25

### Fixed
- add new 4o image gen api fields (f2d3d97)

## [0.9.5] - 2025-04-14

### Fixed
- Fixed resolve streaming request hang during timeout (867477a)

## [0.9.4] - 2025-03-26

### Added
- Added retroactive changelog documenting project history since version 0.8.0 (5c0d501)

### Fixed
- Fixed potential race condition in streaming implementation (42aa402)

## [0.9.3] - 2025-03-25

### Fixed
- Cleanup streaming task in error path (6370ff6)
- Clean up streaming tasks to prevent unexpected messages (634f5f5)
- Remove unused task param (81b6812)

## [0.9.2] - 2025-03-21

### Added
- Support for handling array parameters properly in query string generation (b7e9aff)
- Added query parameter to "new" functions (ab38cf2)
- Added 'include' to API fields for response creation (911964d)
- Added list/map query parameter to endpoints (a9aaca6)

### Fixed
- Proper handling of list output (10ab65b)
- Remove extra list construction (eb72366)

### Changed
- Updated source URL (5c2631c)

## [0.9.1] - 2025-03-18

### Added
- CRUD operations for Chat Completions and Responses (b878dbd)

### Fixed
- Flatten query metadata (bbe5719)

## [0.9.0] - 2025-03-12

### Added
- Responses API endpoint (99ecdec)
- Web-search parameter to chat completions (08fbd03)

### Changed
- Updated dependencies (853f562)
- Removed non-executable docs leaving only links to the API reference (57ae9cc)

### Fixed
- Removed redundant alias (9418f81)

## [0.8.6] - 2025-02-06

### Added
- Redact API token in Finch error logs (4499c77)

### Changed
- Updated dependencies (93a6e4e)
- Improved completion documentation (ce95487)

## [0.8.5] - 2024-12-24

### Added
- Support for developer messages (3b6b11e)
- Support for reasoning models (0390d67)

### Changed
- Updated dependencies (bb0d306)

## [0.8.4] - 2024-12-13

### Added
- Store parameter to Chat Completion API call (64741d5)

## [0.8.3] - 2024-10-19

### Added
- Allow arbitrary HTTP headers to be added to requests (7f20ed7)

## [0.8.2] - 2024-10-11

### Added
- Added option to provide an OpenAI project ID (dfda65c)
- Handle :nxdomain errors (fcd591f)

### Changed
- Updated dependencies (487554a)
- Fixed credo warnings (e45b158)

## [0.8.1] - 2024-09-04

### Added
- Restored completions API (e538b8a)
- Restored completions notebook (2d2c1ba)

### Changed
- Updated dependencies

## [0.8.0] - 2024-07-29

### Added
- Logging for unknown errors (80e6f13)

### Fixed
- Added error handler for closed connections (a03bdc1)

### Changed
- Updated dependencies (86df1c4)

## [0.7.0] - 2024-06-30
