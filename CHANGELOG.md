Changelog
=========

9.7.0
-----

- Added real 3D transforms to `DisplayObject` with the `z`, `scaleZ`, `rotationX`, `rotationY`, and `rotationZ` properties, and the `local3DToGlobal()` and `globalToLocal3D()` methods. All renderers draw with perspective. A subclass that already declares a member with one of these names must rename it.
- Added `matrix3D` with perspective, `perspectiveProjection`, and `getRelativeMatrix3D()` to `Transform`.
- Added `openfl.net.LocalConnection`. Calling another application requires Lime 8.4, and works on desktop and HTML5 targets.
- Added `openfl.data` package with `SQLConnection`, `SQLStatement`, and related classes for local SQLite databases on C++ and Neko targets. Databases that AIR has written can be used, unless they are encrypted.
- Added `openfl.data.EncryptedLocalStore`. Requires Lime 8.4.
- Added `openfl.net.WebSocket` and `openfl.net.ServerWebSocket`. Requires Lime 8.4.
- Added `openfl.media.StageWebView` and `LocationChangeEvent`. Requires Lime 8.4.
- Added `openfl.media.Camera` implementation, `attachCamera()` to `Video`, and `attachCamera()` to `VideoTexture`. Requires Lime 8.4.
- Added `openfl.media.Microphone` implementation, with `SoundCodec`, `MicrophoneEnhancedMode`, and `MicrophoneEnhancedOptions`. Requires Lime 8.4.
- Added `openfl.sensors.Geolocation` implementation for Android, iOS, macOS, and HTML5. Requires Lime 8.4.
- Added `requestSoftKeyboard()` and `needsSoftKeyboard` support to `InteractiveObject`, with `SoftKeyboardEvent` and `softKeyboardRect` on `Stage`, for Android, iOS, and HTML5. Requires Lime 8.4.
- Added video playback on native targets with `NetStream` and `Video`. Requires Lime 8.4.
- Added `appendBytes()`, `appendBytesAction()`, `info`, `play2()`, and `step()` to `NetStream`.
- Added `openfl.media.StageVideo` and the `stageVideos` property to `Stage`.
- Added `call()`, `client`, `addHeader()`, `objectEncoding`, `uri`, and more members to `NetConnection`, which now calls Flash Remoting gateways over HTTP.
- Added `httpIdleTimeout` to `NetConnection`.
- Added `NativeMenu`, `NativeMenuItem`, `ContextMenu`, `ContextMenuItem`, and the `contextMenu` property of `InteractiveObject`. Requires Lime 8.4 to show menus.
- Added `menu` property to `NativeWindow`, `NativeApplication`, `DockIcon`, and `SystemTrayIcon`. Requires Lime 8.4.
- Added `openfl.desktop.NativeDragManager` for drag and drop. Requires Lime 8.4.
- Added support for bitmaps, HTML, rich text, file lists, URLs, and custom formats to `Clipboard`. Sharing them with other applications requires Lime 8.4.
- Added `startResize()`, `alwaysInFront`, `orderToFront()`, `orderToBack()`, `orderInFrontOf()`, `orderInBackOf()`, `notifyUser()`, and `globalToScreen()` to `NativeWindow`.
- Added `type` and `NativeWindowRenderMode` support to `NativeWindowInitOptions`.
- Added `idleThreshold`, `timeSinceLastUserInput`, `systemIdleMode`, `startAtLogin`, `applicationDescriptor`, `publisherID`, and editing commands like `copy()` and `paste()` to `NativeApplication`.
- Added `STANDARD_INPUT_CLOSE`, `STANDARD_OUTPUT_CLOSE`, and `STANDARD_ERROR_CLOSE` to `Event`, and `STANDARD_INPUT_PROGRESS` to `ProgressEvent`, which `NativeProcess` dispatches.
- Added `moveToTrash()`, `moveToTrashAsync()`, `isPackage`, `isSymbolicLink`, `spaceAvailable`, and more members to `File`.
- Added `uploadUnencoded()`, `permissionStatus`, and `requestPermission()` to `FileReference`.
- Added `authenticate` to `URLRequest` and `URLRequestDefaults`, and `setLoginCredentialsForHost()` to `URLRequestDefaults`, for basic authentication.
- Added `StorageVolume`, `StorageVolumeInfo`, and `StorageVolumeChangeEvent` to list drives and detect changes on desktop. Requires Lime 8.4.
- Added `NetworkInfo`, `NetworkInterface`, and `InterfaceAddress`. Requires Lime 8.4.
- Added `NetMonitor` and `NetMonitorEvent`.
- Added gesture events, including `TransformGestureEvent` and `PressAndTapGestureEvent`, which are dispatched when `Multitouch.inputMode` is `GESTURE`.
- Added `startTouchDrag()` and `stopTouchDrag()` to `Sprite`.
- Added `mouseLock`, `assignFocus()`, `setAspectRatio()`, `colorCorrection`, and `displayContextInfo` to `Stage`.
- Added `movementX` and `movementY` to `MouseEvent`, `direction` to `FocusEvent`, and `timestamp`, `touchIntent`, `isTouchPointCanceled`, and `getSamples()` to `TouchEvent`.
- Added `blendShader` to `DisplayObject` and `lineShaderStyle()` to `Graphics`. `BlendMode.SHADER` requires hardware rendering.
- Added working implementation of `ShaderJob` with `ShaderEvent`, which runs a shader with OpenGL into `BitmapData`, `ByteArray`, or `Vector`.
- Added support for `ShaderFilter` to `applyFilter()` and `generateFilterRect()` on `BitmapData`. `applyFilter()` requires OpenGL or WebGL for it.
- Added `setFillMode()` to `Context3D` to render wireframes.
- Added `uploadFromBitmapDataAsync()` and `uploadFromByteArrayAsync()` to `Texture` and `RectangleTexture`.
- Added instanced drawing with `createVertexBufferForInstances()` and `drawTrianglesInstanced()` to `Context3D`, and support for the `iid` register in AGAL. Requires OpenGL 3.3, OpenGL ES 3.0, or WebGL. `profile` on `Context3D` is now `STANDARD_EXTENDED` if a program requests that profile, and the GPU supports it.
- Added `Context3DIndexBufferFormat` and a `bufferFormat` parameter for `createIndexBuffer()` on `Context3D` to use 32-bit indices, for meshes with more than 65536 vertices.
- Added `pixelDissolve()` and `copyPixelsToByteArray()` to `BitmapData`.
- Added `restoreImage()` to `BitmapData` to read the pixels back after `disposeImage()`, or from `BitmapData.fromTexture()`.
- Added `JPEGXREncoderOptions`, but `encode()` on `BitmapData` does not support it.
- Added `HIGH_8X8`, `HIGH_16X16`, and their linear variants to `StageQuality`, `ENHANCED` to `Context3DProfile`, and `D_PAD` to `KeyLocation`. A `switch` over one of these without a `default` case must be updated.
- Added `Collator`, `NumberFormatter`, `CurrencyFormatter`, and `StringTools` to `openfl.globalization`, and support for `DateTimeFormatter` on native targets.
- Added `openfl.utils.RegExp`, which gives the results of ActionScript 3.0's regular expressions on every target. Haxe's `EReg` is still preferred for new code.
- Added `openfl.utils.JSON` with `parse()` and `stringify()` that behave like Flash.
- Added `openfl.utils.Proxy`, `ObjectInput`, and `ObjectOutput`.
- Added `openfl.concurrent` package with `Mutex` and `Condition` for native targets, which requires Haxe 4, and `atomicCompareAndSwapIntAt()`, `atomicCompareAndSwapLength()`, and `shareable` to `ByteArray`.
- Added `Worker`, `WorkerDomain`, and `MessageChannel`, but `Worker.isSupported` is `false`.
- Added `domainMemory` to `ApplicationDomain`.
- Added `openfl.accessibility` package, but no screen reader is told about it yet.
- Added `openfl.html` and `openfl.notifications` packages for source compatibility. Their `isSupported` properties are `false`.
- Added `DefinitionError`, `EvalError`, `MemoryError`, `ReferenceError`, `SQLError`, `SyntaxError`, `URIError`, `VerifyError`, and more error types.
- Added `getErrorMessage()` and `throwError()` to `Error`.
- Added `extract()` to `Sound`, and `computeSpectrum()`, `audioPlaybackMode`, and `useSpeakerphoneForVoice` to `SoundMixer`.
- Added static `broadcast()` to `DatagramSocket` for native targets.
- Added `AudioDeviceManager` and `AudioOutputChangeEvent` for native targets. Requires Lime 8.4.
- Added `start2()`, `selectPaperSize()`, `printableArea`, and more members to `PrintJob`.
- Added `parameters` and `requestedContentParent` to `LoaderContext`.
- Added `actionScriptVersion`, `swfVersion`, `childSandboxBridge`, and `parentSandboxBridge` to `LoaderInfo`.
- Added `loadFilePromise()` to `Loader`.
- Added `registerCursor()` and `unregisterCursor()` to `Mouse`, with `MouseCursorData`. Requires Lime 8.4.
- Added `rumble()` to `GameInputDevice`. Requires Lime 8.3.
- Added key codes for remote controls and television sets to `Keyboard`, and `KeyboardType`.
- Added working implementation of `startCachingSamples()`, `getCachedSamples()`, and `stopCachingSamples()` to `GameInputDevice`.
- Added `IME`, `IMEConversionMode`, `IMEEvent`, `System.ime`, and the `openfl.text.ime` package, so that a component may show what the user composes with an input method editor in its own text. On native targets, `Capabilities.hasIME` is now `true`. HTML5 does not support them, because the browser shows the composition itself.
- Added `TextSnapshot`, and the `textSnapshot` property of `DisplayObjectContainer`, to search the text of `StaticText` children.
- Added `alwaysShowSelection` and `selectedText` to `TextField`.
- Added `TextRenderer`, `CSMSettings`, `TextDisplayMode`, and `TextColorType` for source compatibility with Flash. They do not change how text is drawn.
- Added `hasGlyphs()` to `Font`. On HTML5 it is `true` for every font that has a name, because the browser does not tell.
- Added `getTextRuns()`, `getRawText()`, `getXMLText()`, `insertXMLText()`, and `useRichTextClipboard` to `TextField`, with `TextRun`.
- Added `isFontCompatible()`, `getImageReference()`, and `textInteractionMode` to `TextField`, with `TextInteractionMode` and `Event.TEXT_INTERACTION_MODE_CHANGE`. The mode is always `NORMAL`, and there are no images to return yet.
- Added `display` to `TextFormat`, with `TextFormatDisplay`.
- Added `openfl.text.engine` package with `TextBlock`, `TextLine`, `TextElement`, `ElementFormat`, `FontDescription`, and related classes, to make single lines of text like the Flash Text Engine, including bidirectional text, justification, and tab stops.
- Added `cpuAddressSize` and `languages` to `Capabilities`, and `freeMemory` and `privateMemory` to `System`.
- Added `colorDepth` to `ScreenMode`, and the `mode` and `modes` properties of `Screen` when targeting AIR.
- Added `openfl_flash_strict` define to start with the same `align` and `scaleMode` values on `Stage` as Flash, to let `load()` on `URLLoader` end a load that is still in progress, and to set the `width` and `height` of a `DisplayObject` like Flash: both scales of a turned or skewed object change, mirrored objects are no longer mirrored afterwards, and negative values are ignored.
- Added `openfl_vector_range_errors` define to throw a `RangeError` when an index is out of range on `Vector`, or when the length of a fixed `Vector` changes, like Flash does.
- Added `@:glFragmentSourceFile` and `@:glVertexSourceFile` metadata to `Shader` to read the source code from a file when compiling.
- Added `openfl_max_sound_channels` define to set how many sounds can play at once. The default is still 32, as in Flash.
- Added `openfl_stage3d_skip_idle` define to skip frames in which neither a `Stage3D` nor the display list has changed, instead of drawing both again.
- Added code completion for the metadata of `Shader`, such as `@:glFragmentSource`, with Haxe 4.3 or newer.
- Added `fscommand()` on `Lib` for targets other than Flash.
- Added `CharCodeStrings` to `Keyboard`, and `processCPUUsage` to `System`.
- Added `setNotification()` and `notification()` to `XML`, which call a function for each change of an XML object and of what is below it.
- Improved performance of `filters` by keeping the bitmaps they use, and of `GlowFilter` and `DropShadowFilter` when rendered in software.
- Improved performance of `DisplayObjectContainer` without anything to draw, and of `draw()` on `BitmapData` without masks, when rendered in hardware.
- Improved performance of `Graphics` by reducing allocations.
- Improved performance of uploading bitmaps on HTML5 with `openfl_power_of_two` when their size is a power of two already.
- Improved speed of code completion in projects that embed files with `@:bitmap` and `@:sound`, which were read and encoded for it.
- Fixed `videoCodec` on `NetStream`, which was named `videoCode` by mistake. The old name still works, but is deprecated.
- Fixed `close()` on `Loader`, which only logged that it is not implemented. It now ends the load in progress, without more events.
- Fixed `unload()` on `Loader` doing nothing when the content arrived after an earlier `unload()`.
- Fixed `cancel()` on `FileReference` not stopping an upload, and on `File` throwing an error when nothing is in progress.
- Fixed `upload()` on `FileReference` never sending the file on HTML5, and the `data` of its `uploadCompleteData` event not being a `String`.
- Fixed zeros sent after the end of a `ByteArray` in the `data` of a `URLRequest` on HTML5.
- Fixed `readMultiByte()` and `writeMultiByte()` on `ByteArray`, `FileStream`, and `Socket` to use the requested character set, instead of always using UTF-8.
- Fixed exception when `FileStream` writes an empty `ByteArray` or an empty string with `writeMultiByte()` on HashLink target.
- Fixed `writeUTF()` on `FileStream` to write the length of the string in bytes, instead of in characters, on C++ and HashLink targets, and to accept strings with more than 32767 bytes.
- Fixed `FileStream` never closing after `openAsync()` when `writeUTF()` or `writeObject()` threw an exception for a string that is too long.
- Fixed exception from `writeShort()` on `FileStream` when the value is not between -32768 and 32767, and from `writeByte()` on Neko target when it is not between 0 and 255.
- Fixed `writeBoolean()` on `standardInput` of `NativeProcess` always writing `true`, and `writeBytes()` writing nothing when `length` is omitted.
- Fixed `writeUTF()` on `standardInput` of `NativeProcess` to write the length of the string in bytes, instead of in characters, on C++ and HashLink targets, and to accept strings with more than 32767 bytes.
- Fixed exception from `writeShort()` on `standardInput` of `NativeProcess` when the value is not between -32768 and 32767.
- Fixed `timeout` on `Socket` not being a property that a subclass can override, and a value of `0` leaving no time to connect. The shortest time is now 250 milliseconds, like Flash.
- Fixed AMF data written by `ByteArray`, `SharedObject`, and `Socket` to match Flash, including references, vectors, dictionaries, and typed objects.
- Fixed `SharedObject` to write the same files as Flash when `objectEncoding` is `AMF0` or `AMF3`. Files written by older versions may still be read.
- Fixed `bytesAvailable` on `ByteArray` returning a negative value when `position` is past the end.
- Fixed `NativeProcess` freezing the application on HashLink target when garbage is collected while the process writes nothing, or does not read its input. `ProgressEvent.STANDARD_ERROR_DATA` is now dispatched while the process runs, instead of after it closes its standard output.
- Fixed `NativeProcess` waiting a second after every 32 KB that the process writes, and up to two seconds before `NativeProcessExitEvent.EXIT`. If more than 4 MB have not been read, it still slows down, or discards them if there is no `ProgressEvent.STANDARD_OUTPUT_DATA` or `ProgressEvent.STANDARD_ERROR_DATA` listener, and nothing has ever been read.
- Fixed `standardOutput` and `standardError` on `NativeProcess` throwing an error in listeners for `NativeProcessExitEvent.EXIT`, and in listeners for the events before it, instead of returning the data that has not been read.
- Fixed `NativeProcess` never dispatching `NativeProcessExitEvent.EXIT` after an attempt to read more data than available from `standardOutput` or `standardError`.
- Fixed `NativeProcess` dispatching no events once the main window is closed.
- Fixed `start()` on `NativeProcess` starting a second process that could not be ended while the first one still ran. It throws an `IllegalOperationError` then, like AIR.
- Fixed `start()` on `NativeProcess` leaving the application in `workingDirectory` when the process could not be started, and throwing a `String`. It throws an `ArgumentError` or an `Error` now, like AIR.
- Fixed writes to `standardInput` of `NativeProcess` throwing an error when the process has ended just before. They dispatch `IOErrorEvent.STANDARD_INPUT_IO_ERROR` now. `writeBytes()` throws a `RangeError` for more bytes than there are.
- Fixed arguments of .bat and .cmd files in `NativeProcess` being able to run other programs on Windows. `start()` throws error 3219 when one of them contains `"`, `%`, `&`, `|`, `<`, `>`, `^`, or the end of a line.
- Fixed exception from `endian` and `bytesAvailable` on the streams of a `NativeProcess` that is not running, and data that has not been read being lost after `NativeProcessExitEvent.EXIT`.
- Fixed `exitCode` on `NativeProcessExitEvent` for a program that `exit()` ended. It is `NaN`, as documented. One that had ended by itself before keeps its own.
- Fixed `NativeProcess` to run the commands of `cmd.exe` on Windows, such as `type` or `dir /b` after `/c`, which `cmd.exe` did not find.
- Fixed `arguments` on `NativeProcessStartupInfo` being `null` instead of an empty `Vector`.
- Fixed `decompose()`, `interpolate()`, `interpolateTo()`, and `pointAt()` on `Matrix3D` to return the same results as Flash.
- Fixed `nearEquals()` on `Vector3D` ignoring `w` when the `allFour` parameter is `true`.
- Fixed `Dictionary` treating different objects as the same key when the key type is `Dynamic`, `Object`, or `Any`. A key that was set as an `Int` is now an `Int` again when iterating over the keys, instead of a `String`.
- Fixed the default element of `Vector` to be `null` when its type is `Object`, `Dynamic`, or `Any`.
- Fixed `splice()` on `Vector` removing the wrong elements when the start is negative and new elements are given.
- Fixed volume and pan of `SoundChannel` and `SoundMixer` to match Flash. Volumes above `1.0` now make sounds louder.
- Fixed exception when a `SampleDataEvent.SAMPLE_DATA` listener provides fewer than 2048 samples. The sound ends after playing them, like in Flash.
- Fixed `play()` on `Sound` throwing an error on HashLink when `SampleDataEvent.SAMPLE_DATA` generates the audio and there is no audio device.
- Fixed native applications crashing with Lime 8.4 when the system can open no window for them. They end with a message that says why.
- Fixed `Program3D` with multiple GLSL samplers reading the same texture. Each sampler reads the texture with the number in its name. A program with only one sampler still reads texture `0`.
- Fixed uploading a part of a `VertexBuffer3D`, which replaced the whole buffer. The data is read from its start and written at `startVertex`, like Flash. A part that goes past the end of the buffer still uploads that slice of the data to its start.
- Fixed uploading a part of an `IndexBuffer3D`, which replaced the whole buffer. The data is read from its start and written at `startOffset`, like Flash. A part that goes past the end of the buffer still uploads that slice of the data to its start.
- Fixed `vsyncEnabled` on `Stage` having no effect on native targets (requires Lime 8.4). `VsyncStateChangeAvailabilityEvent` is dispatched too.
- Fixed `<window transparent="true" />` in _project.xml_ having no effect on the first window (requires Lime 8.4). `NativeWindow.transparent` and `systemChrome` tell when it is transparent and borderless.
- Fixed `close()` on `NativeWindow` in a listener for `Event.CLOSING`, after `preventDefault()`, leaving the window open and without its stage.
- Fixed `activeWindow` on `NativeApplication` still being a window after it is closed.
- Fixed red and blue of bitmaps and textures being swapped on native targets where OpenGL doesn't have the BGRA extension, such as some Android emulators.
- Fixed `Context3D` losing vertex buffers when the display list or another `Stage3D` is drawn. Like in Flash, they are kept until `setVertexBufferAt()` is called again, and don't need to be set in every frame. Disposing a `VertexBuffer3D` that is still set no longer stops WebGL from drawing the display list.
- Fixed vertex programs in AGAL version 2 and 3 that use more than 128 constants.
- Fixed `BevelFilter` when it is accessed by the macro context.
- Fixed `draw()` on `BitmapData` drawing nothing, or only black, when the source or one of its parents has a color transform with a multiplier of `0`, or an `alpha` of `0`. Neither applies to the source, like in Flash.
- Fixed `colorTransform` parameter of `draw()` on `BitmapData`, which had no effect when rendered in hardware. When rendered in software, the source is no longer drawn at the wrong position, or without smooth edges when the matrix scales it.
- Fixed color transform of a `DisplayObject` with a `GlowFilter`, `DropShadowFilter`, or another filter that keeps the object being applied twice when rendered in software.
- Fixed place of a `TextField` from a SWF with a filter or `cacheAsBitmap` when it or its parents are scaled or rotated.
- Fixed place and size of a `DisplayObject` with `cacheAsBitmapMatrix` when it or its parents are scaled or rotated.
- Fixed `BitmapData.fromBytes()` and `BitmapData.loadFromBytes()` crashing with Lime versions before 8.2.3 when the `ByteArray` is empty.
- Fixed `drawTriangles()`, `drawQuads()`, and `beginShaderFill()` on `Graphics` being rendered in software, without perspective or shader, after `draw()` on `BitmapData` until the graphics change.
- Fixed shapes drawn with `drawTriangles()` never being hit by `hitTestPoint()` or the mouse, and paths drawn with `GraphicsPathWinding.NON_ZERO` not being hit where they overlap themselves.
- Fixed `matrix` of `beginShaderFill()` on `Graphics` being ignored.
- Fixed `beginShaderFill()` on `Graphics` throwing an error on HashLink when the shader is not a `GraphicsShader`.
- Fixed `size`, `creationDate`, and `modificationDate` on `File` keeping old values when the file was changed by another `File` object or another program, like after `moveTo()`.
- Fixed `resolvePath()` on `File` appending a path that is absolute already: `app:/`, `app-storage:/`, and `file:/` URLs, and on Windows paths with a drive letter and network paths.
- Fixed `url` on `File` keeping the slash before the drive letter of a `file:///C:/` URL, and reading `app-storage:/` URLs wrong. A value that is not a URL throws an `ArgumentError`, like in AIR.
- Fixed `FileStream` ignoring the offset in `readBytes()`, not reading in `FileMode.UPDATE`, reading bytes without a sign in `readByte()`, and losing what was written before `truncate()`. As in AIR, `truncate()` no longer cuts a file that is open in `FileMode.READ` or `FileMode.APPEND`. After `openAsync()`, it now writes at `position` and dispatches `IOErrorEvent.IO_ERROR` for a file that can't be opened, if there is a listener.
- Fixed `nativePath`, `name`, `parent`, and `url` on `File` for paths with `..`, double or trailing separators, drive roots, and network paths, and `canonicalize()` returning `C:` for `C:\` and a wrong path for a network path.
- Fixed `getRelativePath()` on `File` to separate names with `/`, and to return `null` when the other file is not in the directory and `useDotDot` is `false`, like in AIR.
- Fixed `copyTo()` and `moveTo()` on `File` emptying or deleting a file that is copied or moved to itself, also by a link or another name of it, and never ending for a directory that is copied into itself. They throw an `IOError` now. A directory that can't be moved keeps all of its files.
- Fixed `deleteDirectory()` on `File` deleting the contents of directories that are only linked to from the deleted one, and failing for a link to a directory that is gone.
- Fixed `cancel()` on `File` not ending the copying, moving, or deleting that was started. What was started goes on with the same files when the `File` gets another path.
- Fixed the methods of `File` that make directories failing on network paths on Windows.
- Fixed exception when a second asynchronous method of a `File` is called before the first one has completed.
- Fixed `URLLoader` and `URLStream` throwing an error on HashLink when the `url` of the request is `null`. They dispatch `IOErrorEvent.IO_ERROR`, like on other targets.
- Fixed `data` on `URLLoader` not being a `ByteArray` when `dataFormat` is `BINARY` and the server answers with an error.
- Fixed widths of letters in `TextField` when `embedFonts` is `true` on native targets. They are no longer rounded to whole pixels, like in Flash, so lines of embedded text may break in other places.
- Fixed `TextField` losing its selection when it loses focus. The selection is no longer highlighted then, but it is still there, like in Flash.
- Fixed arrow keys, backspace, and delete in `TextField` splitting characters that are stored as surrogate pairs, such as emoji.
- Fixed `setSelection()` and `replaceText()` on `TextField` with an index past the end of the text. The end of the text is used instead, like in Flash.
- Fixed Ctrl+A in `TextField`, or Cmd+A on macOS, which selects all text of any selectable text field now, and not of input fields only.
- Fixed `TextField` using more and more memory when its text keeps changing.
- Fixed fonts with a relative file path in `TextFormat` not being found on native targets when the application is started from another directory.
- Fixed text after a tab, or after another character that the font does not have, being drawn too far to the left on native targets.
- Fixed height of the caret in `TextField`. It is that of the line that it is in, without its leading, instead of that of `defaultTextFormat`.
- Fixed links to `event:` in `TextField` being opened by the browser too when the DOM renderer is used on HTML5.
- Fixed `Shader` detecting uniforms and attributes in GLSL comments.
- Fixed `#version` and `#extension` in the GLSL sources of `Shader` and `Program3D`. The precision that OpenFL adds is placed after them.
- Fixed `TextFormat` losing the font name when merged with a format with an empty font name.
- Fixed `fontType` on `Font`, which is `EMBEDDED` for a registered font, like in Flash.
- Fixed `enumerateFonts()` on `Font` listing a font twice, and listing fonts of the system that were used already when only embedded fonts are asked for. It returns a new array, so that changing it does not change the registered fonts.
- Fixed `registerFont()` on `Font` registering a class twice. It throws the errors that Flash does for `null`, and for a value that is not a font.
- Fixed `StageText` to start with the same font and size as in AIR, 12 pixels in Times New Roman. Its `viewPort` is copied when it is set and read, wrong values throw the errors that AIR does, and using it after `dispose()` throws error `3694`. A listener of `focusOut` or `complete` may call `dispose()`.
- Fixed `Capabilities.os` starting more than one process on Linux.
- Fixed `readUTFBytes()` and `readUTF()` on `ByteArray` for characters that were encoded as surrogates, like Flash.
- Fixed cached bitmaps, `Tilemap`, and `Video` not being drawn after the context of the window is lost.
- Fixed `colorTransform` of `Tile` and `TileContainer` being ignored when rendered with Cairo or canvas, and by `draw()` on `BitmapData`.
- Fixed wrong shader when `draw()` on `BitmapData` is called while the stage is being rendered in hardware.
- Fixed `Shader` losing its parameters and inputs, or still drawing with the old source, when `glFragmentSource` or `glVertexSource` is changed after it was used. Those that the new source has too, with the same type, keep their values.
- Fixed `draw()` on `BitmapData` with a `Matrix` that scales blurring children with `filters` or `cacheAsBitmap`.
- Fixed size of the texture that a `ShaderFilter` receives when the filtered object gets larger or smaller.
- Fixed `Assets` not using a cached `BitmapData` that exists on the GPU only.
- Fixed `getLocal()` on `SharedObject` creating a second object when the default path is passed in as `localPath`.
- Fixed `flush()` on `SharedObject` for data with a `ByteArray`.
- Fixed `SharedObject` losing data that it cannot read, such as an object of a class that the application does not have any more. `flush()` now keeps the old file beside the new one, with `.unreadable` added to its name.
- Fixed `SharedObject` losing its data when the application is stopped, or the disk becomes full, while `flush()` writes the file. `flush()` now writes a second file first, with `.saving` added to its name, and deletes it at the end.
- Fixed `SharedObject` instances not being saved on exit when another one has a value that cannot be saved.
- Fixed anisotropic texture filters on HTML5 target when the browser supports the extension without a prefix.
- Fixed `setRenderToTexture()` on `Context3D` being ignored when the texture is the same as before and only the depth buffer or the anti-aliasing is another.
- Fixed `setScissorRectangle()` on `Context3D` being scaled like the back buffer inside a render texture, with `wantsBestResolution` on a screen with a high resolution.
- Fixed `uploadFromByteArray()` on `Texture`, `RectangleTexture`, and `CubeTexture`, and `setProgramConstantsFromByteArray()` on `Context3D`, reading past the end of a `ByteArray` that is too short. They give a warning now, and take what is there.
- Fixed `setProgramConstantsFromByteArray()` on `Context3D` setting too many registers when `numRegisters` is `-1`, writing past the last register, and setting none when no program is set yet.
- Fixed exception from `setProgramConstantsFromByteArray()` on `Context3D` for a `ByteArray` with a length that is not a multiple of 4, and for many others on HTML5.
- Fixed exception from `dispose()` on `Texture`, `RectangleTexture`, `CubeTexture`, `IndexBuffer3D`, `VertexBuffer3D`, and `Program3D` after `dispose()` on their `Context3D`.
- Fixed a second `dispose()` on `IndexBuffer3D` or `VertexBuffer3D` deleting another buffer on native targets.
- Fixed `upload()` on `Program3D` drawing with the old shaders when the program is already set on its `Context3D`.
- Fixed `setSamplerStateAt()` on `Context3D` having no effect on a texture after the first change, when an AGAL program with `ignoresampler` was the first to use its sampler.
- Fixed `width` and `height` on `Tilemap` not drawing it again.
- Fixed `alpha` on `Tilemap` having no effect in Canvas and Cairo when `tileAlphaEnabled` is `false`.
- Fixed crashes after `addTile()` on `TileContainer` with the container itself or one that it is in, which now gives a warning, and after `swapTilesAt()` with an index that has no tile.
- Fixed `clone()` on `TileContainer` losing the position, scale, rotation, origin, alpha, blend mode, color transform, shader and tileset of the container.
- Fixed `getBounds()`, `hitTestTile()`, `width` and `height` of `Tile` and `TileContainer` for tiles with an origin or a `rect` of their own, and for containers with an empty container inside.
- Fixed `setStencilActions()` on `Context3D` for the front and the back of triangles, where only the last call before `drawTriangles()` had an effect.
- Fixed exception from `upload()` on `Program3D` when an AGAL program reads the same constant as a vector and as a matrix or an array.
- Fixed new values of constants not reaching AGAL programs that also read them through an array, like `vc[va0.x+4]` beside `vc6`.
- Fixed AGAL programs that use `m34` with a matrix in constants, or `m44` with less than all four components of the destination, which drew nothing.
- Fixed exception from `upload()` on `Program3D` when an AGAL program uses `clamp_u_repeat_v` or `repeat_u_clamp_v`.
- Fixed the last mip levels of ATF textures that are not square, which made them black on HTML5 and mobile targets with `mipnearest` and `miplinear`.
- Fixed OpenGL reporting an error on macOS each time something with a texture is drawn, and for textures after the first ones in a `Stage3D`.
- Fixed `present()` on `Context3D` showing an empty picture when nothing was drawn since the last call.
- Fixed `drawToBitmapData()` on `Context3D` giving colors that are too dark where the back buffer is not opaque, and mixing them with the old pixels of an opaque `BitmapData`.
- Fixed `applyFilter()` on `BitmapData` filtering the bitmap itself instead of `sourceBitmapData`, and changing more than the result of the filter.
- Fixed `setPixel32()` and `setVector()` on `BitmapData` keeping the color of pixels that are fully transparent on HTML5 target, like Flash.
- Fixed smoothed bitmaps fading out at their edges when rendered with Cairo.
- Fixed the blend mode of an object that is drawn after a cached container.
- Fixed `filters` and `cacheAsBitmap` of `SimpleButton` having no effect.
- Fixed cached children staying at their old place when the `scrollRect` of a parent is removed.
- Fixed the bitmap of an object with filters staying on the page after everything in it is removed, when rendered with the DOM renderer.
- Fixed `Graphics` triangles with a shader fill ignoring the `alpha` and the color transform of the object, when rendered in hardware.
- Fixed `beginShaderFill()` on `Graphics` drawing nothing but triangles and quads.
- Fixed `InterpolationMethod.LINEAR_RGB` being ignored in gradients. The colors are mixed as light, like in Flash.
- Fixed blurs, glows, and shadows of objects drawn with `draw()` on `BitmapData` being uneven when rendered in hardware, and the edge of a shadow being repeated beside it.
- Fixed `GlowFilter` and `DropShadowFilter` with a color and an `alpha` below `1.0` being too bright when rendered in hardware.
- Fixed `DropShadowFilter` without a blur drawing the object again instead of its shadow, and `inner` having no effect when it is set after the constructor, when rendered in hardware.
- Fixed `NaN` as the `rotation`, `scaleX`, `scaleY`, `width`, or `height` of `DisplayObject`, like Flash.
- Fixed infinite `scaleX` and `scaleY` after setting the `width` or `height` of a `DisplayObject` that has none, like an empty `Sprite`. The scale is `0.0` now, like in Flash, so set it again after adding content.
- Fixed frame script of a `MovieClip` with one frame that was never called.
- Fixed exception when `TouchEvent.TOUCH_ROLL_OVER` is dispatched for the first touch.
- Fixed `Event.SOUND_COMPLETE` never being dispatched on native targets for a sound that is played from its end, or whose `position` is set to it.
- Fixed `soundTransform` on `Sprite` and `SimpleButton` losing `leftToLeft`, `leftToRight`, `rightToLeft`, and `rightToRight`.
- Fixed `close()` on `Sound` not stopping a sound that is loading.
- Fixed `play()` on a `Sound` that is still loading. Only the last channel played, one that was stopped played all the same, and when the load failed each kept its place among the 32 sounds that can play at once.
- Fixed `Loader` never dispatching `Event.INIT` and `HTTPStatusEvent.HTTP_STATUS`, `loadBytes()` never dispatching `ProgressEvent.PROGRESS`, and `bytesLoaded` and `bytesTotal` on `LoaderInfo` staying at `0`.
- Fixed `load()` and `loadBytes()` on `Loader` not ending an earlier load that is still in progress, so that the content was that of the one that finished last.
- Fixed `unload()`, or another `load()`, on a `Loader` that is still loading a _.bundle_ or an asset manifest replacing the default asset library of the program.
- Fixed `loadBytes()` on `Loader` dispatching `Event.COMPLETE` for data that is not an image on HTML5 target.
- Fixed `contentType` on `LoaderInfo` for an image whose file name or request has the type of another one.
- Fixed `bytesLoaded` and `bytesTotal` on `URLLoader`, which were always 0.
- Fixed `createTempFile()` and `createTempDirectory()` on `File` not creating the file or the directory.
- Fixed `uploadFromBitmapData()` on `RectangleTexture` with a `BitmapData` whose size is not that of the texture.
- Fixed `setChildIndex()` on `DisplayObjectContainer` not drawing the new order until something else changes.
- Fixed the default of `bubbles` in the constructors of `KeyboardEvent` and `FocusEvent`, which is `true` in Flash, and of `IOErrorEvent` and `GameInputEvent`, where it is `false`.
- Fixed uncaught error in the browser when a `NetStream` is paused or closed before the video starts.
- Fixed `seek()` on `NetStream` to the end of a file on native targets, which played it from its start again, or threw an error when a listener closed the stream. The `duration` from `onMetaData` is always accepted.
- Fixed error when a listener for `Event.TEXTURE_READY` detaches another `VideoTexture` that shows the same `NetStream` or `Camera`.
- Fixed `appendBytes()` on `NetStream` throwing an error in each frame, or freezing the application, when the configuration of the video is broken or a temporary file cannot be written.
- Fixed a few bytes of `AMF0` data using gigabytes of memory in `readObject()` on `ByteArray` and in `appendBytes()` on `NetStream`. Values that are nested more than 1500 times throw a `StackOverflowError`, instead of ending the application.
- Fixed sound and pictures from `appendBytes()` on `NetStream` running apart when they do not begin together or the sound has a gap, and the last part playing forever, or without sound, after the settings of either change.
- Fixed `appendBytes()` on `NetStream` playing the same part again and again when the times in the bytes go back, as in a file that was joined from several. The rest plays after what is before.
- Fixed `appendBytes()` on `NetStream` reporting `NetStream.Play.Failed` for good when the first bytes hold no key frame, or only sound that cannot be played.
- Fixed the last picture going away, and `NetStream.Buffer.Full` being reported too early, after `seek()` on a `NetStream` with `appendBytes()` on HTML5 target.
- Fixed `seek()` and `appendBytesAction()` on `NetStream` being undone when `onSeekPoint` calls them. Calls of `appendBytes()` from there are ignored, as in Flash.
- Fixed `appendBytes()` on `NetStream` writing its files to `/tmp` on Linux, where other users can read them, and on Android, where there may be no such folder. Files of an application that crashed are deleted a day later.
- Fixed `Video` not being moved by its own or a parent's `scrollRect` when rendered with canvas.
- Fixed `filters` on an object with a `scrollRect` being made from all of the object, instead of what the `scrollRect` shows, when rendered in hardware.
- Fixed `TextField` scrolling a hundred lines for one step of the mouse wheel on HTML5 target, where many browsers count the wheel in pixels.
- Fixed the status, headers, and error data that `URLLoader` reports when `load()` is called again before the earlier load has finished.
- Fixed `FileReferenceList` not loading or filtering files, and `upload()` on `FileReference` not sending the file, on HTML5 target.
- Fixed `save()` on `FileReference` not dispatching `Event.OPEN` and `Event.COMPLETE` on native targets, nor `Event.SELECT` and `Event.OPEN` on HTML5 target.
- Fixed `save()` and `download()` on `FileReference` throwing an error that no program could catch when the file cannot be written. They dispatch `IOErrorEvent.IO_ERROR` now, and so does `load()` for a file that is gone, if there is a listener.
- Fixed `download()` on `FileReference` to begin when the user has chosen where to save the file, instead of dispatching `Event.COMPLETE` before that, or after the user has canceled, and then a second time. On HTML5, it no longer dispatches `Event.CANCEL`.
- Fixed `charCode` of the enter, minus, period, and slash keys of the number pad.
- Fixed `Stage3D` ignoring `preserveDrawingBuffer` of the window when rendered with the DOM renderer.
- Fixed `setTiles()` on `Tilemap` leaving every second one of the old tiles in place.
- Fixed `removeTile()`, `removeTileAt()` and `removeTiles()` on `TileContainer` and `Tilemap` for a `Tile` that was added to another one since: it could not be removed from the first, or lost its new parent.
- Fixed color transforms of the tiles in a `TileContainer` with a `colorTransform` adding up from one tile to the next, and `alphaMultiplier` of a tile's `colorTransform` having no effect, when rendered in hardware.
- Fixed exception with a `ShaderFilter` whose `Shader` has no source, and endless loop when a name in its source starts with `gl_`. A mistyped `#pragma header` or `#pragma body` gives a warning.
- Fixed touch and gamepad events being dispatched twice in the npm version.
- Fixed Flash and AIR externs to match the signatures in _playerglobal.swc_ and _airglobal.swc_.
- Fixed `navigateToURL()` leaving out `data` that is a `String`, and writing a list in `URLVariables` as Haxe prints it.
- Fixed `getLocal()` on `SharedObject` refusing a name with a percent sign, and the error for a name that is `null`.
- Fixed `capsLock` and `numLock` on `Keyboard` being `null` or undefined on dynamic targets.
- Fixed `avHardwareDisable` and `hasMP3` on `Capabilities`, which said that there is no microphone and no MP3 decoder where there are.
- Fixed `serverString` on `Capabilities`, which was always empty.
- Fixed `bind()` and `send()` on `DatagramSocket` throwing an `IOError`, or an error of the system, for a parameter that is wrong.
- Fixed crash when `bytesAvailable` or `bytesPending` is read on a `Socket` that is not connected, and `listen()` on `ServerSocket` throwing an error of the system.
- Fixed `ioError` of a `Socket` whose connection is refused coming only after the `timeout` of 20 seconds.
- Fixed `socketData` of a `Socket` coming after `close` when the last data and the end of the connection arrive together, so that the data could not be read.
- Fixed `Socket` never dispatching `close` on C++ target when the connection is broken off instead of closed.
- Fixed exception in `ServerSocket` when who connects breaks off at once, and from `remoteAddress` and `remotePort` on such a `Socket`.
- Fixed `send()` on `DatagramSocket` throwing an `IOError` when `offset` is past the end and `length` is omitted.
- Fixed `new Socket()` not connecting to port 65535.
- Fixed `data` of `DatagramSocketDataEvent` being emptied after the event, and datagrams of more than 4096 bytes being lost.
- Fixed exception in `load()` on `Sound` when the request is `null`.
- Fixed `muted` on `Accelerometer` being `false` where there is no accelerometer, and the `ArgumentError` of `setRequestedUpdateInterval()` having no message.
- Fixed `localAddress` and `localPort` of a `DatagramSocket` that connects or sends without `bind()`, and of one or a `ServerSocket` that is closed.
- Fixed `screenX`, `screenY`, `sizeX`, `sizeY`, `pressure`, and `timestamp` of mouse and touch events being `0` when they are not given. They are `NaN`, like Flash.
- Fixed `toString()` on `PermissionEvent`, `SoftKeyboardEvent`, `NativeWindowDisplayStateEvent`, and `StageOrientationEvent` writing a number for a word, and on `PermissionError` leaving out the quotes.
- Fixed `clone()` on events replacing a text that is `null` with an empty one.
- Fixed `pan`, `leftToLeft`, `leftToRight`, `rightToLeft`, and `rightToRight` on `SoundTransform` not following each other.
- Fixed `parseXML()` on `XMLDocument` leaving out what follows an end tag in the wrong place.
- Fixed `localName`, `prefix`, `attributes`, `childNodes`, and the siblings of an `XMLNode` that a program changes.
- Fixed `URLVariables` not reading or writing several values of one name, and throwing an error for damaged escapes on HTML5 target.
- Fixed `URLLoader` not sending `data` that is a `String` or a number with `GET`, not escaping spaces and characters above ASCII in an address, and not setting a `Content-Type` for some data.
- Fixed `readBytes()`, `writeBytes()`, `writeUTF()`, and `writeUTFBytes()` on `ByteArray` throwing errors of Haxe or of the target instead of `RangeError`, `MemoryError`, and `TypeError`.
- Fixed the byte order mark at the start of a text not being left out by `readUTF()`, `readUTFBytes()`, and `toString()` on `ByteArray`, and by `URLLoader`.
- Fixed `Timer` not running any more when its last `TIMER` event is dispatched, so that a listener could not raise `repeatCount`.
- Fixed `willTrigger()` of a `DisplayObject` not asking its parents.
- Fixed `isAccessible()` on `Keyboard` returning `false`.
- Fixed `dispatchEvent()` keeping what listeners stopped or prevented when an event is dispatched a second time.
- Fixed `isXMLName()` on `Lib` not knowing letters beyond ASCII and names that start with `xml`.
- Fixed `encodeURIComponent()` on `Lib` encoding `!`, `'`, `(`, `)`, `*`, and `~` on native targets.
- Fixed `getDefinitionByName()` on `Lib`, and `getDefinition()` and `hasDefinition()` on `ApplicationDomain`, not finding a class by its name in ActionScript, such as `flash.display::Sprite`.
- Fixed `Dictionary` with functions or `Bool` values as keys, and with a key that is `NaN`.
- Fixed `appendChild()`, `prependChild()`, `insertChildAfter()`, and `insertChildBefore()` on `XML` leaving a node in the parent it had. Like Flash, they move it.
- Fixed ActionScript code such as `x.b = y.@k` on `XML` replacing the element with the text instead of setting its text.
- Fixed a `QName` whose name starts with `@` not finding attributes in `XML`.
- Fixed `XML` not taking two references such as `&#xD83D;&#xDE00;` as the one character that they are the halves of. HashLink threw an error for them.
- Fixed the constructor of `SampleDataEvent` not taking the position and the data.
- Fixed `call()` on `ExternalInterface` leaving out all arguments after one that is `null`, and taking the text of a function only in brackets and on one line.
- Fixed `data`, `srcAddress`, `srcPort`, `dstAddress`, and `dstPort` on `DatagramSocketDataEvent` being read only.
- Fixed `FileListEvent` not being possible to make without `files`.
- Fixed `load()` on `URLLoader`, `upload()` and `download()` on `FileReference`, and `sendToURL()` and `navigateToURL()` on `Lib` throwing an error of the target for a request that is `null`. They throw a `TypeError`, like Flash.
- Fixed `upload()` on `FileReference` changing the request it is given, leaving out its headers, and sending a list in `URLVariables`, or variables given as a text, in another way than Flash.
- Fixed `ioError` of `Socket` and `SecureSocket`: a host that is not found is said after `connect()`, so that the constructor can say it too, and the event has the text and the `errorID` that Flash gives (`2031`). On HTML5 it is an `IOErrorEvent` now, not an `Event`.
- Fixed `SecureSocket` waiting for its `timeout` when a connection is refused.
- Changed `ByteArray` methods that read past the end to leave `position` where Flash does, and `EOFError` to have an `errorID` of `2030`.
- Changed `uncompress()` on `ByteArray` to throw `IOError` when the data is not valid, as documented.
- Fixed `FileStream` taking an error while a file is read for the end of the file. `openAsync()` dispatches `IOErrorEvent.IO_ERROR`, and `copyTo()` and `moveTo()` on `File` throw an `IOError`.
- Changed `readBytes()` on `FileStream` to write at `offset` in the `ByteArray`, like in AIR. Previously, it wrote at the `position` of the `ByteArray` and moved it. To add to what is in a `ByteArray`, pass its `length` as the `offset`.
- Changed the errors of `File` and `FileStream` to have the classes and the `errorID` values of AIR, like `IOError` with `3003` for a missing file. Previously, many were an `Error` without a number. The end of a file is an `openfl.errors.EOFError`, where `open()` had a `haxe.io.Eof`.
- Changed `clone()` on `File` to no longer copy the event listeners and the `data` of the original, like in AIR.
- Changed `Clipboard` to keep each format separately. Previously, all formats shared the same text, so `getData()` with `HTML_FORMAT` could return plain text.
- Changed `OPEN_URL` on `InvokeEventReason` to `"openUrl"`, like AIR.
- Changed default `PerspectiveProjection` values to a `fieldOfView` of `55.0` degrees, like Flash. Reading `fieldOfView` now returns degrees instead of radians.
- Changed a number that is set for a `Bool` parameter of a `Shader` to count as in Flash, where the fraction is dropped: `1` is true on every target, and `0.5` is false.
- Changed `appendText()` and `htmlText +=` on `TextField` to no longer scroll a field without focus, like Flash. Set `scrollV` to `maxScrollV` to show the text that was added.
- Changed `hitTest()` on `BitmapData` to include fully transparent pixels when the threshold is `0`, like Flash. Use a threshold of `1` to ignore them.
- Changed `getDefinition()` and `hasDefinition()` on `ApplicationDomain` to find no classes in a domain that the program creates, like Flash. Use `ApplicationDomain.currentDomain` instead.
- Changed `renderMode` on `NativeWindowInitOptions` to default to `AUTO` instead of `null`, like AIR.
- Changed `MouseEvent`, `KeyboardEvent`, and `TouchEvent` constructors in the Flash externs to omit parameters that are available in AIR only.
- Changed `AudioOutputChangeEvent`, `MediaEvent`, `ShaderEvent`, `CameraRoll`, `CameraRollBrowseOptions`, `CameraUI`, `MediaPromise`, `InterfaceAddress`, `NetworkInfo`, `NetworkInterface`, and `Geolocation` to no longer be final, like Flash.
- Changed the error that `new Timer()` throws for a negative `delay` to a `RangeError`, like Flash.
- Fixed `StyleSheet` to read CSS like Flash: comments, selectors with commas, at-rules, and the first value when a property has several. `styleNames` keeps the order of the styles, `getStyle()` returns a copy that can be changed without changing the style, `transform()` returns the same formats, and a subclass that overrides `transform()` changes the text of a `TextField`.
- Fixed `htmlText` on `TextField` to read HTML like Flash: tags that are not closed or not closed in order, attributes, entities, line breaks, lists, tabs, margins, comments, and `condenseWhite`. The bullet of a list item is no longer a character of `text`.
- Fixed `htmlText` on `TextField` to return HTML for the formats that the text has now, like Flash, instead of the text that it was last set to, which it still returns when there is a `styleSheet`.
- Fixed `bullet` on `TextFormat` having no effect. The bullet is drawn beside the first line of the paragraph, which is 36 pixels further in, like in Flash.
- Fixed `setTextFormat()` on `TextField` changing the `defaultTextFormat`, and `defaultTextFormat` changing text that is there already. Like in Flash, it is for text that is set or added to an empty `TextField` later.
- Fixed `getTextFormat()` and `setTextFormat()` on `TextField` when the range spans more than one format, or has only one of its indices.
- Fixed `appendText()` and `replaceText()` on `TextField` losing the selection.
- Fixed `textColor`, `backgroundColor`, and `borderColor` on `TextField` keeping more than 24 bits, `sharpness` keeping values that are not between `-400` and `400`, and `antiAliasType` being `ADVANCED` by default, instead of `NORMAL`, like in Flash.

9.6.0 (??/??/2026)
------------------

- Added `openfl.xml` package with the `XMLDocument` and `XMLNode` classes from ActionScript 2.0, and the `XML` and `XMLList` classes from ActionScript 3.0, for content ported from Flash. Haxe's `Xml` is still preferred for new code.
- Added `selectionHighlightColor` and `selectionTextColor` to `TextField` to customize the appearance of selected text.
- Added `thickness` to `TextField`, which currently has no effect on targets other than Flash and AIR.
- Added `letterSpacing` support to `TextFormat` on HTML5 target.
- Added `setProgramConstantsFromArray()` to `Context3D`, and `uploadFromArray()` to `IndexBuffer3D` and `VertexBuffer3D`, to use `Array` instead of `Vector`.
- Added support for ETC2 compressed textures.
- Added support for `ANISOTROPIC2X` and higher texture filters in AGAL shaders.
- Added `startMove()` to `NativeWindow`.
- Added hardware rendering to additional `NativeWindow` instances, which were always rendered in software before.
- Added support for the character set in `readMultiByte()` on `ByteArray` on HTML5 target, for text that isn't valid UTF-8.
- Added `readMultiByte()` to `FileStream` when reading synchronously.
- Added `soundTransform` to `Sprite`.
- Added `browserZoomFactor` and `vsyncEnabled` to `Stage`, and `VsyncStateChangeAvailabilityEvent`.
- Added `SoftKeyboardEvent` and `SoftKeyboardTrigger`.
- Added `runtimeVersion` and `runtimePatchLevel` to `NativeApplication`.
- Added `openfl_capabilities_version` define to customize the version in `Capabilities.version`.
- Added `useCache` and `cacheResponse` to `URLRequest` and `URLRequestDefaults`, which have an effect on Flash and AIR targets only.
- Added `imageDecodingPolicy` to `LoaderContext`.
- Added `close()` to `NetConnection`.
- Added `pauseForGCIfCollectionImminent()` to `System`.
- Added `pageDomain` and `showSettings()` to `Security`.
- Added `setPropertyIsEnumerable()` to `Object` for completeness, but it throws an exception on targets other than Flash and AIR.
- Added optional `id` parameter to the constructors of `ArgumentError`, `IllegalOperationError`, `IOError`, `RangeError`, `SecurityError`, and `TypeError`.
- Added dispatch of `Event.INIT` and `Event.COMPLETE` to `loaderInfo` of `Stage` on startup.
- Added weak references to object keys of `Dictionary` on C++ target when `weakKeys` is `true`. An entry is removed when nothing else references its key.
- Added more event types to the `openfl_pool_events` define.
- Added `isBold` and `isItalic` detection from Lime 8.4 to populate `fontStyle` on `Font`.
- Added fonts installed by the current user to `enumerateFonts()` on macOS and Linux.
- Added default window icon on Linux.
- Added default fonts to webassembly target.
- Added `...rest` argument to `push()`, `unshift()`, and `splice()` on `Vector` in npm version.
- Improved performance of `Vector` iterators, `EventDispatcher`, `Graphics`, `Socket`, and vertex and index buffer uploads by reducing allocations.
- Improved performance of growing a `ByteArray` on Neko target.
- Fixed `Event.INVOKE` not being dispatched when a listener was added after the first frame.
- Fixed `sandboxType` on `Security` to return `APPLICATION` on native targets, and `REMOTE` or `LOCAL_WITH_FILE` on HTML5 target.
- Fixed `exactSettings` on `Security` to be `true` by default, as documented.
- Fixed `loaderInfo` of content loaded by `Loader` to be the `contentLoaderInfo` of the `Loader` instead of the application's.
- Fixed `root` on `DisplayObject` returning the main class when the object is added directly to the stage. It returns the stage instead, like Flash.
- Fixed `getDefinition()` and `hasDefinition()` on `ApplicationDomain` for class names that use `::`, like `getDefinitionByName()`.
- Fixed wrong return value from `dispatchEvent()` when `preventDefault()` was called and propagation was stopped.
- Fixed `stopPropagation()` in the capturing phase not stopping listeners on the target.
- Fixed event state getting corrupted when an event is dispatched again while it is still being dispatched.
- Fixed missing capturing phase for events dispatched to `Stage`.
- Fixed `toString()` and `getStackTrace()` on `Error` to start with the name of the error, like Flash.
- Fixed trailing separator in `nativePath` on `File`.
- Fixed `dropTarget` when dragging over a child of the dragged `Sprite`.
- Fixed hit test when a container and all of its hit children have `mouseEnabled` set to `false`.
- Fixed `hitTest()` on `BitmapData` to include pixels with an alpha value that is equal to the threshold. A threshold of `0` still ignores fully transparent pixels.
- Fixed overridden methods like `addChild()` getting called internally by `DisplayObjectContainer`. Overrides of `addChildAt()` and `removeChild()` are called for direct calls only.
- Fixed exception in `mouseX` and `mouseY` when the stage can't be found.
- Fixed `Event.ENTER_FRAME` being dispatched once for each window to display objects that are not on a stage.
- Fixed bounds of strokes in `Graphics` to match Flash. The `width` and `height` of shapes with an outline may be a few pixels smaller.
- Fixed fills and strokes in `Graphics` not closing or not starting at the right position when `moveTo()` is omitted.
- Fixed extra line drawn by `Graphics` after `drawRect()`, `drawCircle()`, and similar methods with a fill.
- Fixed draw commands in `Graphics` changing when a `Matrix` or `Vector` parameter is modified and used again.
- Fixed `readGraphicsData()` on `Graphics` returning the arrays of a gradient instead of copies, and throwing an exception for a bitmap or gradient fill without a matrix.
- Fixed many issues with `scale9Grid`, including negative scale, hit tests, gradients, `drawTriangles()`, `drawQuads()`, and grids with `x` or `y` that isn't `0.0`.
- Fixed linear gradients with a skewed matrix, and radial gradient fills with an elliptical matrix. On HTML5 target, strokes with a radial gradient are still circular.
- Fixed intersecting fills and color transforms when `Graphics` is rendered in hardware. Shapes that intersect within one fill leave a hole, as they do in software and in Flash. Use a separate `beginFill()` for each shape to fill them all.
- Fixed `scrollRect` showing an extra row and column of pixels when rendered in hardware.
- Fixed blurry `Bitmap` when the stage is scaled up and `smoothing` is `false`, including on high-DPI screens. Set `smoothing` to `true` for the previous appearance.
- Fixed `BlendMode.DARKEN` and `BlendMode.LIGHTEN` on webassembly target.
- Fixed `draw()` on `BitmapData` for sources that are scaled to `0.0`, sources that are transformed, and `TextField`.
- Fixed `alpha` on `GlowFilter` and `DropShadowFilter` when there is more than one blur pass. Values below `1.0` are more visible than before.
- Fixed `totalGPUMemory` on `Context3D` to count the resources of the context only.
- Fixed `driverInfo` on `Context3D` to be `Disposed` after the context is disposed, like Flash.
- Fixed `Context3D` ignoring a change of depth and stencil or anti-aliasing when rendering to the same texture again, and rendering to the wrong texture after another one is created for rendering.
- Fixed `Shader` detecting uniforms and attributes in GLSL comments.
- Fixed updating `contentsScaleFactor` on `Stage` and the size of `Stage3D` when a window moves to a screen with a different scale.
- Fixed negative `width` and `height` on `TextField`, which are now ignored.
- Fixed `textWidth` on `TextField` including indents and margins.
- Fixed width of `TextField` with `autoSize` ignoring `rightMargin` of its `TextFormat`.
- Fixed selection of `TextField` following the mouse after `MouseEvent.MOUSE_UP` propagation is stopped, and getting lost after double-click.
- Fixed `TextField` without focus scrolling when its text is set. It still scrolls to text that is added with `appendText()` or `htmlText +=`.
- Fixed letters of some fonts being too wide at small sizes in `TextField` with Lime 8.4.
- Fixed `TextFormat` losing the font name when merged with a format with an empty font name.
- Fixed `enumerateFonts()` on `Font` skipping some file types and default fonts.
- Fixed names of default fonts of the system, like "Arial", using the `_serif` font in `TextField` on native targets.
- Fixed `concat()` on `Vector` with `null` on HTML5 target.
- Fixed negative `length` on `ByteArray`, which is now ignored.
- Fixed old bytes in `ByteArray` coming back after `clear()` when it is made longer again.
- Fixed `os` on `Capabilities` starting a new process on Linux every time that it is read.
- Fixed Flash and AIR externs to match the signatures in _playerglobal.swc_.
- Changed Lime compatibility warning to be displayed for Lime 9.0.0 and newer, instead of Lime 8.4.0.
- Updated to Lime 8.4. A warning is displayed for older versions.

9.5.2 (05/13/2026)
------------------

- Fixed blurry text on native platforms that use Cairo.
- Fixed `blendMode` being ignored when calling `draw()` on `BitmapData` when the source is also `BitmapData` instead of a `DisplayObject`.
- Fixed FPS rounding its value up to the next integer sometimes by switching to `Std.int()`.
- Fixed ignored `scale9Grid` for `Graphics` for certain rotation values that Flash supports.
- Fixed `draw()` on `BitmapData` not accounting for `x` and `y` values of `scrollRect`.
- Fixed `stage.align` and `stage.scaleMode` when rendering in OpenGL.
- Fixed `stage.align` parsing to match the abbreviated values that Flash supports.
- Fixed rest argument for `formatToString()` on `Event` class when targeting Haxe 4.2 or newer.
- Fixed Cairo rendering when graphics content is larger than the maximum texture dimensions.
- Fixed Command key keyboard shortcuts for actions like copy and paste on iOS, iPadOS, and tvOS.
- Fixed reading text from clipboard too frequently on paste into `TextField`.
- Fixed `Sprite` container failing to update its cached bitmap when final child is removed.
- Fixed `scrollRect` failing to update rendered display object when `cacheAsBitmap` is also true.
- Fixed webassembly compilation issues with shaders.

9.5.1 (02/16/2026)
------------------

- Fixed custom shaders failing when rendering `Graphics` fills with hardware.
- Fixed `TextField` rendering at incorrect scale on HiDPI screens after drawing it to `BitmapData`.
- Fixed drawing display objects to `BitmapData` with matrix that includes negative scale values.
- Fixed setting `TextField` width to `0.0` failing to hide the text field and rendering it at its original size instead.
- Fixed incorrect order of `ROLL_OVER` and `MOUSE_OVER` events. Now `ROLL_OVER` is dispatched first.
- Fixed result of `getBounds()` if child has only one of `scaleX` or `scaleY` set to `0.0`, but not both.
- Fixed fast update paths for `scaleX` and `scaleY` setters to require `rotation` to be `0.0` instead of checking raw transformation matrix values.
- Fixed hardware rendering issues with multiple `NativeWindow` instances by forcing additional windows to be rendered in software as a temporary workaround for now.
- Fixed clipping of `Graphics` on native targets by aligning render transform scale with allocated surface size.
- Fixed missing `ScreenMode` extern for Adobe AIR.
- Fixed `__init__` code to restore compatibility with `modular` Haxelib.
- Fixed unnecessary redundant variable assignement in `SecureSocket`.
- Fixed `Vector` incorrectly enumerating the `fixed` field in npm version.

9.5.0 (11/11/2025)
------------------

- Added new, more accurate `scale9Grid` implementation for `Graphics`. Set the new `openfl_legacy_scale9grid` define to restore legacy behavior.
- Added `orientation`, `deviceOrientation`, `supportedOrientations`, `supportsOrientationChange` and `autoOrients` properties, `setOrientation()` method, and `StageOrientationEvent.ORIENTATION_CHANGE` event to `Stage`. You must check the value of `supportsOrientationChange` to determine if they may be used on the current target.
- Added `safeArea` property to `Screen` to get the region of the screen without cutouts or rounded corners.
- Added `BevelFilter` implementation.
- Added `passwordChar` property to `TextField` to allow customizing the password mask character.
- Added `strikethrough` property to `TextFormat` to allow rendering a line striking out the text.
- Added `getFileBytes()`, `getFileText()`, `saveBytes()`, and `saveText()` static helper methods to `File` class.
- Added implementation of AGAL2 opcodes `ddx`, `ddy,` `ife`, `ine`, `ifg`, `ifl`, `els`, and `eif` to Stage 3D.
- Added `IDisplayObjectLoader` interface for loading custom `openfl.display.Loader` content.
- Added `LARGE_HXSF` and `LARGE_JSON` to `ObjectEncoding` to support reading and writing larger objects with `ByteArray`.
- Added support for rendering more than 16384 tiles in `Tilemap`.
- Added `Event.CLOSING` event to `NativeWindow`, which may be cancelled.
- Added readable `type` property to `NativeWindow`, but it cannot yet be customized in `NativeWindowInitOptions`.
- Added static `ofValues()` helper function to `Vector` as an alternative to `ofArray()` that accepts a `...rest` argument instead of an array.
- Added support for `drawEllipse()`, `drawCircle()`, and `drawRoundRect()` with basic fills (but no strokes) when `Graphics` is forced to be rendered in hardware.
- Added bitmap and shader fills when using `drawRect()` and `Graphics` is forced to be rendered in hardware.
- Added solid color fills when using `drawTriangles()` and `drawQuads()` and `Graphics` is forced to be rendered in hardware.
- Added setter for `url` property on `File` class.
- Added `...rest` argument to the `push()` method of `Vector` when the Haxe version is 4.2 or newer.
- Added internal `clippingLayer` property to `DisplayObject` for use with SWF library to support shared masks.
- Added `metaData` property to `DisplayObject` for potential future use by SWF library.
- Added support for externalizable traits in AMF `ByteArray` data.
- Added support for vectors in AMF `ByteArray` data.
- Fixed missing final `ProgressEvent.PROGRESS` before `Event.COMPLETE` on `Sound` load.
- Fixed missing detection of new mouse target after mouse events or transformation, including dispatch of appropriate over/out events.
- Fixed values of `setSelection()` getting lost while dragging selection in `TextField` when it has not scrolled.
- Fixed default caret and selection indices on `TextField` to be `0`.
- Fixed missing exceptions when calling `getLineText()` and `getLineOffset()` with negative line numbers.
- Fixed `openfl.utils.Object` incorrectly returning a function unbound to `this` when resolving with member access on HTML5 target.
- Fixed passing `null` for `uvtData` parameter when calling `drawTriangles()` on `Graphics`.
- Fixed gradient fill not getting cleared when forcing hardware rendering of `Graphics`.
- Fixed incorrect `align` behavior on `Stage` when `scaleMode` is `NO_BORDER` or `SHOW_ALL`.
- Fixed `BitmapData` with `disposeImage()` recreating shaders too frequently to improve performance.
- Fixed `DisplayObject` failing to dispose some of its `cacheAsBitmap` internal `BitmapData` objects to improve memory usage.
- Fixed `Graphics` rendering not clearing an internal flag in some situations, leading to rendering every frame unnecessarily.
- Fixed `loaderInfo.width` and `loaderInfo.height` not being initialized with the dimensions of the first window.
- Fixed `opaqueBackground` on `DisplayObject` not rendering correctly.
- Fixed `fillRect()` on `BitmapData` when backed by a hardware texture.
- Fixed using incorrect underline position and thickness on native targets that use Cairo, when available.
- Fixed compatibility with Haxe 5 `IMap` interface on `Dictionary`.
- Fixed `durationchanged` event listener type on video to `durationchange` in `NetStream` on HTML5 target.
- Fixed many variables that defaulted to `Dynamic` because they did not declare a type and were not initialized.
- Fixed use of newer `setTransform()` overload on HTML5 target to use older overload for wider browser compatibility.
- Changed `URLVariables` to remove support for `;` as a delimiter for better compatibility with Flash, which uses only the `&` character.
- Changed _index.html_ template to use `mobile-web-app-capable` instead of deprecated `apple-mobile-web-app-capable`.
- Changed `Graphics` and `TextField` on the HTML5 target to reuse `BitmapData` to improve performance and to properly dispose texture to improve memory usage.
- Changed `TextField` on the HTML5 target to remove an implicit `moveTo()` on its internal `Graphics`, to improve performance and fix issues after implementing `scale9Grid`.
- Changed `Assets.getMusic()` to fall back to `getSound()` if music isn't a Vorbis file.

9.4.2 (10/01/2025)
------------------

- Fixed wrong mouse positions used by calculations on `TextField` double- and triple-click.
- Fixed `TextField` double-click word selection when caret is immediately after the last character in a word.
- Fixed `TextField` double-click selecting word on different line when caret is at beginning or end of line.
- Fixed `Tilemap` being unable to render more than 16384 tiles.
- Fixed `Graphics` incorrectly clearing the line style on `endFill()`.
- Fixed `readGraphicsData()` forcing alpha to `1` for `BEGIN_FILL` command.
- Fixed Stage 3D getting positioned too close to top-left of Stage on HiDPI screens.
- Fixed `mask` not getting cleared from `DisplayObject` if it set on a new `DisplayObject` instead.
- Fixed negative width and height on `scrollRect` not getting clamped to `0.0`.
- Fixed `File` path canonicalization to better handle exceptions, remove `.` and `..`, and further improve compatibility.
- Fixed `File` failing to copy directory when calling `copyTo()` in some situations.
- Fixed missing default fonts for `_sans`, `_serif`, and `_typewriter` on iOS and iPadOS.
- Fixed incorrect shape cache key in `TextFormat` after certain properties are changed.
- Fixed exception when drawing to `Graphics` and `graphics.__cairo` is `null`.
- Fixed crash when drawing `Graphics` to `BitmapData` and only `clear()` and `lineStyle()` were called.
- Fixed expansion of environment variables on Windows in `File` paths.
- Fixed scissor rect size when using `openfl_dpi_aware` define.
- Fixed exception in `File` when specifying root path (`/`) or a child of root.
- Fixed invalid characters in `url` value of `File`.
- Fixed broken rendering of `scale9Grid` when a region's width or height is `0.0`.
- Fixed detection of char code when Caps Lock is enabled.
- Fixed `ColorMatrixFilter` not returning a copy from `matrix` getter.
- Fixed double slash when listing content of root path (`/`) on non-Windows platforms.
- Fixed exception in `File` when attempting to get parent of root path (`/`).
- Fixed UTF-16 versus UTF-8 code paths in `TextLayout` for cppia and other targets.
- Fixed setting `x`, `y`, or `alpha` in `DisplayObject` to `NaN`, which should convert to `0.0` instead.
- Fixed `ctrlKey` and `controlKey` values on `MouseEvent` that weren't consistent with `KeyboardEvent`.
- Fixed unnecessary matrix clone in `transform` setter of `DisplayObject`.
- Fixed `null` default blend mode in `DisplayObjectRenderer`, which should have been `NORMAL`.
- Fixed missing `typeReference()` on `Vector` externs for `flash` target.
- Fixed memory leak in WebKit by clearing and resetting Canvas context on disposal.
- Fixed case where `ENTER_FRAME` event failed to properly register in `DatagramSocket`.
- Fixed `DatagramSocket` sometimes returning `null` for `localAddress` when using wildcards.
- Fixed `DatagramSocket` value for `localAddress` when binding to `0.0.0.0`.
- Fixed exception in `SimpleButton` when parent uses `cacheAsBitmap` and `downState` is `null`.
- Fixed `setTextInputRect` not working on macOS because it was called before setting `window.textInputEnabled` to `true`.
- Fixed `TextField` not respecting changes to `antiAliasType` and `sharpness` on native targets.
- Fixed `BlurFilter` sometimes cutting off parts of the blur effect.
- Fixed `ShaderFilter` cache not getting cleared on transformation changes.
- Fixed value of `bubbles` property on `Event` when using `openfl_pool_events`.
- Fixed text updates not getting batched in `FPS` when using `gl_stats`.
- Fixed uninitialized `$global.$haxeUID` in openfl-js library.

9.4.1 (12/19/2024)
------------------

- Fixed some broken gradient rendering caused by the new implemention of `SpreadMethod` in 9.4.0
- Fixed incorrect drawing positions after calling `graphics.curveTo()` or `graphics.cubicCurveTo()`
- Fixed incorrect `scrollRect` clipping at extreme scaling levels
- Fixed crash when using hardware-only bitmaps with `beginShaderFill()` to use a solid black fallback color instead
- Fixed `ServerSocket` returning value of `0.0.0.0` for `localAddress` if that value was passed to `bind()`
- Fixed incorrect hit testing when graphics contains a mix of line styles
- Fixed conditional in `TextLayout` to allow cppia target compilation

9.4.0 (10/21/2024)
------------------

- Added `openfl_enable_experimental_update_queue` define, which enables an optimized update queue to improve rendering performance
- Added `url` property to `openfl.filesystem.File` class
- Added `workingDirectory` static property to `openfl.filesystem.File` class
- Added dispatch of `Event.CUT`, `Event.COPY`, `Event.PASTE`, and `Event.SELECT_ALL` events to focused display object when keyboard shortcuts are used
- Added `upload()` implementation to `FileReference` for HTML5 (it already existed for native)
- Added `app:` URI scheme for files that translates to `File.applicationDirectory`
- Added `app-storage:` URI scheme for files that translates to `File.applicationStorageDirectory`
- Added support for `dataFormat = VARIABLES`, which sets `data` property to a new `URLVariables` object
- Added `encodeURIComponent()` and `decodeURIComponent()` to `openfl.Lib`
- Added `describeType()` to `openfl.Lib`
- Added word selection to `TextField` by double-clicking and dragging
- Added dispatch of `Event.OPEN` and `ProgressEvent.PROGRESS` events to `openfl.media.Sound`
- Added support for `SpreadMethod.REPEAT` and `SpreadMethod.REFLECT` for gradients in `openfl.display.Graphics` when targeting HTML5
- Added uncaught error events for exceptions thrown in functions called by `dispatchEvent()`, `Lib.setInterval()` and `Lib.setTimeout()`
- Added `openfl.display.ScreenMode` implementation
- Added `mode`, `modes`, and `visibleBounds` properties to `openfl.display.Screen`
- Added `withCredentials` property to `URLRequest` to be used on HTML5 target for cross-origin requests
- Added dispatch of `Event.CLOSE` to `openfl.net.DatagramSocket` class if bind fails
- Added `readInt64()` and `writeInt64()` to `ByteArray`
- Added `addToOutput()`, `interpolateToOutput()`, `polarToOutput()` and `subtractToOutput()` to `openfl.geom.Point`
- Added `intersectionToOutput()` and `unionToOutput()` to `openfl.geom.Rectangle`
- Added `deltaTransformPointToOutput()` and `transformPointToOutput()` to `openfl.geom.Matrix`
- Added `getRelativeMatrix3DToOutput()` to `openfl.geom.Transform`
- Added `decomposeToOutput()`, `deltaTransformVectorToOutput()`, `interpolateToOutput()`, and `transformVectorToOutput()` to `openfl.geom.Matrix3D`
- Added `addToOutput()`, `crossProductToOutput()`, and `subtractToOutput()` to `openfl.geom.Vector3D`
- Added `toMatrix3DToOutput()` to `openfl.geom.PerspectiveProjection`
- Added `projectVectorToOutput()` to `openfl.geom.Utils3D`
- Added `totalMemoryNumber` to `openfl.system.System`
- Fixed support for reading and writing classes that implement `IExternalizable` interface to `ByteArray`
- Fixed support for reading and writing `openfl.Vector` to `ByteArray`
- Fixed `rotation` property on display objects not being clamped to the range between `-180.0` and `180.0`
- Fixed `Capabilities.playerType` value on `sys` targets, which should return "Desktop" instead of "StandAlone"
- Fixed utest library breaking the default HTML5 template, and added `openfl_enable_utest_legacy_mode` define to restore old behavior, if desired
- Fixed `AsyncErrorEvent` not being able to accept other types besides `haxe.io.Error`
- Fixed bad calculation of `TextField` bounds that sometimes accounted for the "gutter" twice
- Fixed incorrect letter spacing after changing the font size on `TextField` on native targets
- Fixed missing `TypeError` when setting `text` or `htmlText` to `null`
- Fixed using hardware-only `BitmapData` with `beginBitmapFill()` and `drawTriangles()` on `Graphics`
- Fixed types of many local variables that defaulted to `Dynamic` because they didn't define a type and weren't initialized for type inference
- Fixed `Lib.getDefinitionByName()` support for `::` between package and base name
- Fixed missing error handling in `FileReference.load()` for HTML5 target
- Fixed passing another `ByteArray` to `ByteArray.writeObject()`
- Fixed behavior of `openfl_enable_handle_error` and `openfl_disable_handle_error` defines
- Fixed `openfl.net.Socket` incorrectly attempting to connect if `host` is `null`
- Fixed null exception in `openfl.net.Socket` when trying to get addresses or ports and the socket is not connected
- Fixed value of `localPort` on `openfl.net.Socket` class when the system selects the next available port
- Fixed null exception sometimes thrown from calling `close()` on `openfl.media.Sound` class
- Fixed certain `ByteArray` values that weren't defaulting to `BIG_ENDIAN` when reading or writing AMF data
- Fixed `deleteDirectory()` on `openfl.filesystem.File` class failing to delete sub-directories when `deleteDirectoryContents` parameter is `true`
- Fixed crash on calling `listen()` on `openfl.net.Socket` when `backlog` parameter is `0` and targeting Neko
- Fixed `NativeWindow` dispatch of `Event.ACTIVATE` and `Event.DEACTIVATE` on mobile
- Fixed `connected` property on `Socket` returning `null` instead of `false` by default

9.3.4 (07/22/2024)
------------------

- Fixed `close()` method on `Sound` failing to stop `SoundChannel`
- Fixed memory leak in `TextField` if removed from stage while focused
- Fixed memory leak in `Stage` when tracking double-click events
- Fixed memory leak in `Stage` when setting `focus` property to `null`
- Fixed missing translation of `&apos;` when parsing `htmlText` on `TextField`
- Fixed missing automatic `stopDrag()` when object is removed from stage after `startDrag()`
- Fixed missing exception when attempting to add a display object as a child of itself
- Fixed calculation of `scrollRect` and Stage 3D scissor rect bounds when rendering
- Fixed `download()` method on `FileReference` when targeting HTML5
- Fixed `Socket` failing to detect closure from remote host
- Fixed value of `clickCount` on `MouseEvent`
- Fixed unspecified behavior from `null` key in `ObjectPool`
- Fixed many local variable types inferred incorrectly as `Dynamic` instead of something more specific


9.3.3 (03/13/2024)
------------------

- Disabled `useWeakReference` support for `addEventListener()` on cpp target due to incompatibilities (but it is still enabled on html5 target)
- Fixed possibility of setting `scrollH` and `scrollV` outside of allowed range
- Fixed vector graphics rendering incorrectly when `scale9Grid` is set, and added `openfl_force_gl_cacheasbitmap_for_scale9grid` define to re-enable the old behavior
- Fixed socket connect timeout being ignored in some situations
- Fixed `DeviceRotation` and `Geolocation` classes not found when targeting AIR
- Fixed crash when using compressed texture with `Tilemap`
- Fixed crash when highlighting text with ligatures
- Fixed exception on URL encoding when non-string value passed to `URLVariables`
- Fixed missing separator between directory and file in result of `File.getDirectoryListingAsync()`
- Fixed certain classes being exposed to flash target, when they should be available in the air target only
- Fixed `--macro include("openfl")` when targeting flash or air
- Fixed compilation of `FileReference` on non-sys desktop targets
- Fixed `ByteArray` incompatibility with `haxe.io.Bytes`

9.3.2 (11/08/2023)
------------------

- Fixed playback of very long sounds by changing arithmetic to avoid integer overflow
- Fixed exception when calling `draw()` on `BitmapData` when `readable` is `false`
- Fixed `Sound` not playing when calling `play()` immediately after `load()`, but before `Event.COMPLETE`
- Fixed `Sound` incorrectly throwing exception about valid `SampleDataEvent` range when listener generates zero samples
- Fixed `Sound` incorrectly throwing exception about valid `SampleDataEvent` range when `play()` is called between `load()` and `Event.COMPLETE`
- Fixed `Sound` incorrectly continuing to dispatch `SampleDataEvent.SAMPLE_DATA` after a previous dispatch generated zero samples
- Fixed `SoundChannel` ignoring `stop()` when generating audio with `SampleDataEvent.SAMPLE_DATA`
- Fixed `SoundChannel` failing to dispatch `Event.SOUND_COMPLETE` when `SampleDataEvent.SAMPLE_DATA` listener generates zero samples or is stopped
- Fixed `FileReferenceList` not dispatching `Event.CANCEL` when zero files are selected on html5 target, to better match `FileReference`
- Improved error message when calling `Sound.fromFile()` when file cannot be loaded

9.3.1 (10/17/2023)
------------------

- Compatibility fixes for Haxe 3 and Haxe 4.0.x and the npm release

9.3.0 (10/16/2023)
------------------

- Added `SampleDataEvent.SAMPLE_DATA` to `Sound` class
- Added `openfl.net.SecureSocket` class implementation
- Added `openfl.display.NativeWindow` class implementation
- Added partial `openfl.desktop.NativeApplication` implementation, including `applicationID`, `exit()`, `Event.ACTIVATE`, `Event.DEACTIVATE`, `InvokeEvent.INVOKE` for launch command line arguments, and properties to test if features are supported
- Added `openfl.display.Screen` class implementation
- Added `openfl.net.FileReferenceList` class implementation for html5 target
- Added `upload()` implementation to `FileReference` for sys targets
- Added `updateAfterEvent()` to `MouseEvent`, `KeyboardEvent`, `TouchEvent`, and `TimerEvent`
- Added `separator` and `lineEncoding` properties to `File` class
- Added `localPort`, `localAddress`, `remotePort`, and `remoteAddress` to `Socket` class on sys targets
- Added `useWeakReference` support to `addEventListener()` on html5 and cpp targets
- Added support for referencing environment variables, like `%PROGRAMFILES%` in `File` path values on Windows
- Added various enum, event, and error types to improve parity with types available in Adobe AIR
- Added basic implementation of `flash.text.StageText` that falls back to `TextField`, similar to AIR desktop
- Replaced `String` with `EventType` in `FileListEvent`, `DatagramSocketEvent`, and `ServerSocketConnectEvent` for better compile-time checks
- Fixed Flash/AIR compatibility for `DatagramSocketEvent`, and `ServerSocketConnectEvent` classes
- Fixed wrong type on `size` for `FileReference` and `File` to make it `Float` instead of `Int` (Some code may need to use `Std.int()` after this change)
- Fixed missing `controlKey` property on `MouseEvent`
- Fixed missing `Event.OPEN` dispatch from `download()` on `FileReference`
- Fixed corrupted binary files from `download()` on `FileReference`
- Fixed cut and copy not being blocked by `TextField` when `displayAsPassword` is true
- Fixed missing `Event.OPEN`, `HTTPStatusEvent.HTTP_STATUS`, `HTTPStatusEvent.HTTP_RESPONSE_STATUS`, and `DataEvent.UPLOAD_COMPLETE` events from `upload()` on `FileReference`
- Fixed `responseHeaders` on `URLLoader` that should have defaulted to an empty array instead of null
- Fixed `HTTPStatusEvent.HTTP_STATUS` on `URLLoader`, which should not have included `responseURL` and `responseHeaders`
- Fixed missing `HTTPStatusEvent.HTTP_RESPONSE_STATUS` on `URLLoader`, which is where `responseURL` and `responseHeaders` should have been
- Fixed runtime exception when using hardware-only texture with `beginBitmapFill()` by drawing black rectangle instead
- Fixed `BackgroundWorker` deprecation warning when using `File` and `FileStream` after `ThreadPool` is introduced in Lime
- Fixed events being dispatched from wrong thread when using asynchronous `File` APIs
- Fixed dragging to scroll in `TextField` when scaled, by switching to `getBounds()`
- Fixed empty `data` value on `URLLoader` when dispatching `IOErrorEvent.IO_ERROR` and server returned a response
- Fixed `Vector.ofArray()` on flash/air targets
- Fixed wrong signature on `Socket` constructor, which should not have had default values
- Fixed incorrect "Lime Application" window title when targeting Adobe AIR on desktop
- Fixed missing cleanup code when closing windows and shutting down application that could lead to memory leaks
- Fixed event listener issue in `TextField` by comparing stage values to avoid issues with multiple windows or null stage
- Fixed typo in name of `Context3DAlphaMaskShader` class
- Fixed `FlashGraphics` being included in other targets under some circumstances by adding `#if flash` conditional
- Fixed `openfl.globalization`, `Namespace`, and `QName` issues in npm version
- Fixed incorrect condition that caused issues in `ShapeCache`
- Fixed `Socket` incorrectly dispatching `Event.CONNECT` for unconnected sockets on Windows
- Fixed wrong caps/joints in line style returned by `readGraphicsData()`
- Added `openfl_hack_fix_chrome_text` define to workaround a bug in Chrome that garbles text
- Added `openfl_disable_text_measurement_cache` define to allow the `TextField` shape measurement cache to be optionally disabled

9.2.2 (05/31/2023)
------------------

- Updated flash target externs for Haxe 4.3 compatibility
- Resolve new `@:enum abstract` warnings for Haxe 4.3 by replacing with `enum abstract`, if current Haxe version supports it
- Fixed `TextField` keyboard shortcut support to account for AltGr key
- Fixed double timer in `TextField` that would cause caret to keep blinking on focus out
- Fixed exception in `TextField` rendered by Cairo when the text contains ligatures
- Fixed `null` exception in `FileReference.browse()` when no files are selected on html5 target
- Fixed incorrect `accept` attribute on html5 input element if type filter is used once, but not second time
- Fixed `Context3D` scissor rectangle (again), with better fix for both classic display list and Stage 3D
- Fixed text for AM and PM returned by `DateTimeFormatter` on html5 target
- Fixed default locale on html5 for `DateTimeFormatter` and `LocaleID`
- Fixed drawing display object with `visible == false` to `BitmapData`, which should have made it temporarily visible
- Fixed default fallback `QName.uri` value to match flash target
- Fixed bounds calculation of `Graphics.cubicCurveTo()`
- Fixed "Select error 22" exception when creating many `Socket` objects at once
- Fixed uncaught exception when creating a `Socket`
- Fixed invalid `null` value passed to `Vector` constructor on flash target
- Fixed possible incorrect detection of current stage on `TextField` mouse up
- Fixed `Transform.matrix3D` setter vertical scale value
- Fixed default `blendMode` used by `ShaderFilter`
- Fixed setting `topExtension`, `rightExtension`, `bottomExtension`, and `leftExtension` in `ShaderFilter`
- Fixed compilation of `RenderEvent` for flash target
- Fixed issue where setting `width` and `height` of `Video` was sometimes ignored
- Fixed missing `System.totalMemory` and `System.gc()` on HashLink
- Fixed `Graphics.lineGradientStyle()` to allow `null` values for `alphas` and `ratios` parameters, similar to `beginGradientFill()`
- Fixed default fallback value for `ratios` parameter in `Graphics.lineGradientStyle()` and `beginGradientFill()`
- Fixed `Graphics` (and text) jitter on HiDPI screens when using hardware acceleration by snapping to nearest device pixel instead of nearest stage pixel
- Added missing parameters to `Context3D.drawToBitmapData()` in flash target externs
- Added new `openfl_disable_graphics_pixel_snapping` define to optionally disable pixel snapping on `Graphics` tx/ty transformation
- Translate environment variables that appear in `File` path on Windows
- When using flash target with Haxe 4.3, Lime 8.0.2 is required

9.2.1 (02/21/2023)
------------------

- Improved shader debug logging on html5 target
- Fixed `Socket` error handling missing some exceptions
- Fixed `Context3D` scissor rectangle when scaling for HiDPI screens
- Fixed ignored user input after changing `TextField.type` to `INPUT` when it already has focus
- Fixed `TextField` exception when calculating `scrollV`
- Fixed double constructor in SWF library
- Fixed rendering of `StaticText` when using `-Dcairo`
- Fixed `scrollRect` changes not affecting display objects with `cacheAsBitmap` or `filters`
- Fixed exception in `Font.fromFile` when path is null
- Fixed generation of temp file path to avoid using one that already exist
- Fixed null exception in `FileStream` when calling `close()` on already closed stream
- Fixed `OutputProgressEvent` on flash/air targets
- Temporarily limited length of `File` dialog filter types to one until Lime allows more than one

9.2.0 (08/30/2022)
------------------

- Added `openfl.text.StyleSheet` implementation for `TextField`
- Added `scaleMode` implementation to `Stage`
- Added automatic scaling on HiDPI screens when `window.allow-high-dpi` enabled in project (use `-Dopenfl-disable-hdpi` to restore old behavior)
- Added `File`, `FileStream`, and `FileMode` in the `openfl.filesystem` package to read and write files on native platforms
- Added `openfl.desktop.NativeProcess` to run executables on native platforms
- Added `openfl.display.ChildAccess` abstract to simplify access to nested display objects
- Added `openfl.net.IDynamicPropertyOutput` and `openfl.net.IDynamicPropertyWriter` interfaces
- Added `openfl.net.Responder`, `openfl.utils.Namespace`, and `openfl.utils.QName` classes
- Added `isXMLName`, `registerClassAlias`, and `getClassByAlias` static methods to `openfl.Lib`
- Added `condenseWhite` property to `TextField` for `htmlText` whitespace removal
- Added `openfl.globalization.DateTimeFormatter` implementation for HTML5 and Flash (defaults to en_US on native platforms)
- Added `some` and `every` methods to `Vector`
- Added session cookie management for `URLLoader` on native platforms
- Added Stage 3D to the DOM renderer on HTML5
- Added optional text measurement with DIV on HTML5 (use `-Dopenfl-measuretext-div`)
- Added `fromBundle` static method to `openfl.utils.AssetLibrary`
- Improved `TextField` DOM rendering and measurement on HTML5
- Improved `Font.enumerateFonts` to return device fonts, if specified
- Improved visibility of focused `TextField` on mobile by specifying its global rectangle
- Improved `restrict` parsing in `TextField` when it contains multiple `^` characters
- Improved `<li>` element rendering in `TextField` by adding line breaks and displaying bullets
- Improved `htmlText` parsing in `TextField` for HTML entity character codes like `&#38;` and `&#x20AC;`
- Improved positioning of underline in `TextField`
- Improved `URLVariables` syntax compatibility with Flash by adding `@:arrayAccess`
- Improved implementation of `openfl.utils.Object`
- Improved output file size when Lime sets *disable_preloader_assets*
- Improved `getMusic` method on `Assets` to allow streaming Vorbis files on native platforms
- Improved FLA library support by allowing `Sprite` to be used as linkage base class
- Fixed rendering of UTF-8 characters on macOS
- Fixed the last line in a `TextField` getting cut off sometimes when auto-sized
- Fixed inconsistent letter spacing in `TextField`
- Fixed missing bold and italic variants in `TextField` on native platforms
- Fixed missing `Event.OPEN` dispatch in `Loader` and `URLLoader`
- Fixed missing bubbling of `TextEvent.LINK`
- Fixed signature of `splice` method on `Vector`
- Fixed missing dispatch of `FocusEvent.MOUSE_FOCUS_CHANGE` in some situations
- Fixed rendering of `openfl.text.StaticText`

9.1.0 (04/10/2021)
------------------

- Updated for Haxe 4.2
- Added `openfl.net.ServerSocket` for TCP sockets on native platforms
- Added `openfl.net.DatagramSocket` for UDP sockets on native platforms
- Added `openfl.utils.ObjectPool`
- Added shape caching to improve `TextField` rendering performance
- Migrated OpenFL sources to a simpler package structure for better tooling compatibility
- Improved `Loader` to prevent use of `addChild`/`removeChild` methods
- Improved dynamic field access on `openfl.utils.Object` references
- Improved handling of new lines and line breaks in `TextField`
- Improved handling of layout calculations in `TextField`
- Improved the rendering of selected text in `TextField`
- Improved the performance when using nested `TileContainer` instances with `Tilemap`
- Fixed an issue where `graphics.lineStyle` could cause an additoinal draw
- Fixed a rounding issue that could clip `graphics` rendering by one pixel
- Fixed `sprite.transform.colorTransform` to return a new `ColorTransform` object
- Fixed issues rendering some `bitmap.scrollRect` objects on the HTML5 canvas renderer
- Fixed issues rendering some gradient fills on HTML5 canvas renderer
- Fixed an incorrect reference when dispatching some `MouseEvent.ROLL_OUT` events
- Fixed renderer remaining active on `Tilemap` that includes no tiles


9.0.2 (08/17/2020)
------------------

- Fixed a regression when targeting Flash


9.0.1 (08/17/2020)
------------------

- Fixed paths for internal packages for case-sensitivity


9.0.0 (08/14/2020)
------------------

- Added the new MovieClip `Timeline` API for powering custom MovieClip frames and behaviors
- Added `shaderFilter.invalidate()` to force redraw of a filter if necessary
- Migrated OpenFL sources to a new package structure for better collaboration
- Migrated SWF support to an external library (using the new `Timeline` API)
- Improved `sprite.addChild` to reduce recursion and improve performance
- Improved the OpenGL implementation of glow, blur and drop shadow shaders
- Improved the behavior of `VideoTexture` upload and `TEXTURE_READY` events
- Improved double-click behavior on `TextField` to select a whole word
- Improved cancel behavior for `FocusEvent.KEY_FOCUS_CHANGE`
- Improved `sprite.buttonMode`+`focusRect` to dispatch `MouseEvent.CLICK` on space/up/enter
- Improved the automatic tab focus order for display objects
- Improved support for tab focus order on HTML5
- Fixed event dispatch from `NetStream` objects
- Fixed `touchEvent.isPrimaryTouchPoint` behavior for touch end, tap and cancel
- Fixed TextField rendering on Haxe 4 to use UTF-16 on platforms that need it
- Fixed support for AGAL highp precision
- Fixed additional drawn line in some `Graphics` commands
- Fixed _sans, _serif and _typewriter fonts for macOS Catalina
- Fixed the pixel rounding behavior for `Graphics` to be consistent with other objects
- Fixed setting `scrollV`/`scrollH` on `TextField` before dispatching `Event.SCROLL`
- Fixed `Std.is()` deprecation warnings using Haxe 4.2
- Fixed dispatch of `TextEvent.TEXT_INPUT` on DOM `TextField`


8.9.7 (06/20/2020)
------------------

- Updated to allow Lime 7.9.*
- Fixed compiler error using Haxe 4.1 and HTML5
- Fixed compiler warnings using Haxe 4.1 and HTML5


8.9.6 (01/27/2020)
------------------

- Update to allow Lime 7.7.*
- Reverted `TextField`, filter and renderer changes made in 8.9.2 through 8.9.5
- Suspended these improvements until the next major release
- Forced NPM versions of the library to use WebGL 1
- Improved SWFLite libraries to use a UUID and have a more reliable root value
- Improved the behavior of `textField.mouseWheelEnabled`
- Improved the behavior of `context3D.totalGPUMemory`
- Improved `NetStream` to allow HTML5 MediaStream instead of a URL
- Fixed an issue where `MovieClip` would behave like a button when `buttonMode` was disabled
- Fixed a possible crash issue with multi-line text selection
- Fixed `textField.setTextFormat` when the `TextFormat` object has null values
- Fixed some missing methods in `openfl.utils.AssetManifest` for parity with Lime
- Fixed `soundTransform.volume` when playing HTML5 video
- Fixed support for `event.preventDefault` on `MOUSE_WHEEL` events
- Fixed texture flush for AGAL shaders that do not have an alpha texture
- Fixed key modifier values for mouse events when coming back to the window


8.9.5 (09/11/2019)
------------------

- Fixed support for both 32- and 64-bit Neko on Windows (for Haxe 3 and 4)
- Fixed rendering position of SWF-based `TextField` instances with filters
- Fixed rendering of updated `TextField` instances when using filters
- Fixed instances where incorrect blend modes were applied in Cairo rendering
- Fixed workaround for `compareMethods` on HL target within `EventDispatcher`


8.9.4 (09/05/2019)
------------------

- Reverted UTF character changes to investigate a different fix
- Fixed support for 64-bit Neko on Windows (included in Haxe 4 RC 4)
- Fixed a possible issue when using `@:bitmap` assets on HTML5


8.9.3 (09/04/2019)
------------------

- Updated for Haxe 4 RC 4
- Improved the quality of `scale9Grid` rendering in hardware
- Improved support for rendering UTF character sets with `TextField`
- Fixed a type error when running on C++ platforms
- Fixed incorrect scale value when using `openfl.geom.Transform`
- Fixed support for array-based form parameters when making HTTP requests
- Fixed use of an incompatible OpenGL call when using the Electron target
- Fixed reference to objects that could prevent GC in event pool behavior
- Fixed the value for the `ClipboardFormats.TEXT_FORMAT` type


8.9.2 (08/20/2019)
------------------

- Updated to Lime 7.6.*
- Improved `GlowFilter` with hardware shaders for inner and knockout glow
- Improved the memory used when using hardware filters
- Improved support for margins, `indent`, and `blockIndent` in `TextField`
- Improved AGAL item count in converted shaders
- Improved the performance of `TextField` when translating position
- Improved `BitmapData.fromTexture` to support `Texture` and `RectangleTexture`
- Improved the performance of `Tilemap` with multiple child containers
- Improved the hardware implementation of `DropShadowFilter`
- Improved performance of `bitmapData.copyPixels` on HTML5 using `alphaBitmapData`
- Improved rendering when using HTML5 -Ddom
- Fixed `scrollRect` rendering behavior
- Fixed a possible runtime error when using `VideoTexture`
- Fixed parsing issues when using `textField.htmlText`
- Fixed issues when selecting multiple lines of text in a `TextField`
- Fixed text styles following new-line breaks
- Fixed a parsing issue for AGAL conversion when referencing an indirect register
- Fixed dispatching of roll out and touch out events in some cases
- Fixed the behavior of alpha PNG and 8-bit lossless exports from SWF files
- Fixed culling when using `graphics.drawTriangles`
- Fixed issues where `Loader` did not fully unload previously loaded content
- Fixed `Loader` to properly disallow access to `DisplayObjectContainer` APIs
- Fixed multiple cases in `SimpleButton` where state was not changed properly


8.9.1 (05/14/2019)
------------------

- Updated to Lime 7.4.*
- Added initial support for custom base classes from SWF resources
- Improved `Video` to allow cross-origin requests when targeting HTML5
- Improved support for indexed PNG images generated from SWF resources
- Improved the scroll behavior in input `TextField` instances
- Fixed a layout issue when combing `wordWrap` and `autoSize` in `TextField`
- Fixed a possible crash when initializing `SWFLite` instances
- Fixed a possible infinite loop issue in `TextField`
- Fixed the behavior of `textFormat.url` when the `url` is unset


8.9.0 (04/01/2019)
------------------

- Updated support for Haxe 4 dev versions
- Updated to Lime 7.3.*
- Added `ByteArray` `fromArrayBuffer`, `loadFromBytes` and `loadFromFile` for NPM
- Added `openfl.events.EventType` abstract for strictly typed event listener support
- Added initial support for `scale9Grid` from SWF assets and Cairo and canvas renderers
- Added initial support for `fileReference.browse` and `fileReference.load` on HTML5
- Added `openfl.utils.clearTimeout` on NPM releases
- Improved HTML5 `SharedObject` to save based on the URL path not the server name or protocol
- Improved performance of SWFLite when searching for exported class names and applying alpha
- Improved behavior of generated AS3 externs (for use with Apache Royale)
- Improved edge map calculation when exporting SWF shapes
- Improved `cacheAsBitmap` to respect `scrollRect` bounds (if present)
- Improved `ByteArray.readObject` with AMF to return the actual object decoded
- Moved internal code style to use the Haxe "formatter" library for consistency
- Fixed incorrect rendering when calling `graphics.drawTriangles` multiple times
- Fixed the behavior of `matrix3D.deltaTransformVector` to ignore translation
- Fixed the SWFLite exporter on NPM releases so that JPEG processing is properly supported
- Fixed the logic when switching between batches within `Tilemap` on render
- Fixed support for `byteArray.compress` when targeting Flash
- Fixed support for `dictionary.each()` when targeting Flash
- Fixed an issue with the calculation in `tileset.hasRect`
- Fixed the bounds calculation for `graphics.drawQuads`
- Fixed handling of `byteArray.position` in `sound.loadCompressedDataFromByteArray`
- Fixed support for the `samples` parameter in `sound.loadPCMFromByteArray`
- Fixed handling of `byteArray.position` in `sound.loadPCMFromByteArray`
- Fixed the constructor of `openfl.Vector` in some cases for NPM releases
- Fixed an issue where incorrect text layout could cause an infinite loop
- Fixed an issue where the wrong texture was used when re-using custom shaders
- Fixed an issue in SWF conversion where PNG data was written with the wrong compression
- Fixed issues with cache invalidation when setting `bitmap.width` and `height`
- Fixed issues with processing class names in SWFLite exporter


8.8.0 (01/07/2019)
------------------

- Added `ByteArray.defaultEndian` property
- Updated canvas `TextField` renderer to use text baseline for more consistent rendering
- Updated the types for `KeyboardEvent` on Flash to improve support for `switch` cases
- Improved `UncaughtErrorEvents` handler to not run on debug by default
- Initial support for mouse wheel support in `TextField` scrolling
- Disabled some incorrect HTML5 canvas renderer blend modes
- Fixed the behavior of `ByteArray.defaultObjectEncoding`
- Fixed a possible infinite loop when applying word wrap to narrow `TextField` instances
- Fixed a regression in marking `scrollRect` changes as dirty
- Fixed a regression in HTML5 DOM rendering when objects are removed from the stage
- Fixed dirty object calculation for `removeChild` in some renderers
- Fixed issues in SWF processing to improve NPM/Haxelib release compatibility
- Fixed `Loader` to dispatch an error if `Loader.loadBytes` returns a null `BitmapData`
- Fixed some issues with multi-format `TextField` line breaking
- Fixed some minor issues for users trying to use OpenFL with unsupported Haxe versions
- Fixed some issues with `Graphics` objects being dirty when using `cacheAsBitmap`
- Fixed missing `Event.CONTEXT3D_CREATE` event if `requestContext3D` is called again
- Fixed support for using AMF0/AMF3 object formats in NPM `ByteArray`
- Fixed the behavior of `MovieClip` with `buttonMode` but with `enabled` false
- Fixed some issues when setting the `CubeTexture` sampler state
- Fixed support for disabling the context menu on browsers that show on mouse down
- Fixed unnecessary Lime version warning when running `openfl create`
- Fixed a case where `Stage3D` could render when the context had not been cleared
- Fixed `Sound.getLength` for sounds streamed from OGG Vorbis audio files


8.7.0 (12/04/2018)
------------------

- Updated to Lime 7.2.*
- Added `stage.fullScreenSourceRect` support
- Added initial `tile.getBounds` and `tile.hitTestTile` APIs
- Added support for using `<tab>` to set focus (`tabIndex`, `tabChildren` etc)
- Improved several internal APIs for better memory and performance
- Improved the quality of `DropShadowFilter` and `GlowFilter`
- Improved `DisplacementMapFilter` to support software rendering
- Improved support for Haxe 4 preview 5
- Improved the behavior of `simpleButton.enabled` and `simpleButton.mouseEnabled`
- Improved the behavior of `movieClip.buttonMode`
- Improved the behavior of `MouseEvent.RELEASE_OUTSIDE`
- Improved the quality of `bitmapData.perlinNoise`
- Improved the rendering of `cacheAsBitmap` objects with alpha
- Improved the GL renderer to respect `StageQuality.LOW` to disable smoothing
- Improved the standard index.html template for cases when the window is transparent
- Improved rendering in `TextField` with underlined text
- Improved handling of HTML5 text when we know the font ascent/descent at compile-time
- Improved `MovieClip` framescript timing and reliability
- Improved SWF class generation with additional properties and more reliability
- Fixed setting transforms for `cacheAsBitmap` objects
- Fixed an internal issue when pooling `ColorTransform` that could fail in recursion
- Fixed the `TextFormat` extern types to not have an extra field
- Fixed texture upload for HTML5 video when video was not ready yet
- Fixed a regression when performing the letterboxing logic on non-resizable windows
- Fixed an issue where fonts on native targets had the wrong baseline
- Fixed incorrect handling of transforms for same frames in SWF timeline animations


8.6.4 (10/19/2018)
------------------

- Improved ES module imports at top-level by making all types available


8.6.3 (10/19/2018)
------------------

- Set Lime to use a hard-coded version (unless -Ddisable-version-check)
- Improved updating of `Stage3D` `VideoTexture` when video is seeking
- Fixed cache invalidation in `Bitmap` when using `filters`
- Fixed how `Context3D` scissoring was handled in non-shared `Stage3D` context
- Fixed some issues with software `GlowFilter` and `DropShadowFilter`


8.6.2 (10/15/2018)
------------------

- Fixed an issue when using custom WebGL rendering in NPM version
- Fixed an issue in NPM samples that do not size the stage immediately


8.6.1 (10/15/2018)
------------------

- Fixed use of `VideoTexture` with cube geometry
- Fixed a regression in the behavior of `scrollRect`
- Fixed an issue where the bottom of some HTML5 text could be cut off
- Fixed issues when applying `DropShadowFilter` to `TextField` in software


8.6.0 (10/12/2018)
------------------

- Added initial support for `PixelSnapping` in hardware rendering
- Added initial support for `DisplacementMapFilter` (hardware only)
- Added `generate="true"` support for SWF `BitmapData` symbols
- Improved `BitmapData.fromFile` (and similar methods) when an image fails to load
- Improved texture smoothing behavior for hardware shader filters
- Improved synchronization between display list shaders and `Stage3D` shader programs
- Fixed a regression where `TextField` could fail to render on hardware
- Fixed a regression in the behavior of `textField.getTextFormat` with default parameters
- Fixed the clip rectangle for `sprite.scrollRect` on hardware rendering
- Fixed `stage.color` to return a 32-bit value
- Fixed `Context3D` scissoring with a width or height of 0
- Fixed an issue where `scrollRect` could show a pixel improperly
- Fixed issues when compiling using `-Dtelemetry`
- Fixed a Haxe 4 compiler deprecation warning


8.5.1 (09/27/2018)
-----------------

- Improved handling of context loss if context is not restored by the next frame
- Fixed a regression in indexed hardware `graphics.drawTriangles` rendering
- Fixed minor compile errors when using some optional defines


8.5.0 (09/26/2018)
------------------

- Migrated OpenGL rendering internally to use `Stage3D` instead of calling GL directly
- Added support for multiple `Stage3D` instances (initially 2 on mobile, 4 on desktop)
- Added OpenGL state caching in `Context3D` (unless `-Dopenfl-disable-context-cache`)
- Added `Context3DProgramFormat`, with initial support for GLSL shaders in `Context3D`
- Added `stage.context3D`, present when hardware acceleration is enabled
- Added pressure values to `TouchEvent`
- Added `application.meta.version` to the default application template
- Added `PerspectiveMatrix3D` to `openfl.utils`
- Removed prefixes on `imageSmoothingEnabled` internally to remove HTML5 warnings
- Removed types deprecated since OpenFL 8.0
- Improved performance in `drawQuads` and `Tilemap` when using a hardware renderer
- Improved shaders to use `highp` float values when available
- Improved each `Stage3D` to use its own buffers (unless `-Dopenfl-share-context`)
- Improved `Font.registerFont` to allow registering font instances in addition to classes
- Improved HTML5 font rendering to use font ascender/descender values if present
- Fixed a regression in `TextField` clipping when using `scrollX`
- Fixed support for OpenGL-based video on HTML5
- Fixed many issues related to `Stage3D` state conflicts with the display list renderer
- Fixed compilation issues in Haxe 4 development builds
- Fixed an issue where hardware `cacheAsBitmap` could result in blank textures
- Fixed dispatch of `MOUSE_MOVE` event before dispatching `MOUSE_LEAVE`
- Fixed a regression in setting `displayObject.alpha` when changing its `colorTransform`
- Fixed a regression in the visibility of the mouse cursor when using `Mouse.hide`
- Fixed a regression in setting `event.target` on events dispatched from the display list


8.4.1 (08/13/2018)
------------------

- Fixed an issue where the Flash preloader could dispatch complete multiple times
- Fixed a regression in processing SWF assets for Haxelib releases
- Fixed an issue with stenciling on Stage3D projects that use display list masks
- Fixed the value of `ExternalInterface.objectID` on single HTML5 embeds


8.4.0 (08/08/2018)
------------------

- Updated to Lime 7.0.0 (with backward support for Lime 6.4)
- Merged doc sources into runtime sources for better display server support
- Removed generated documentation from NPM releases to make them smaller
- Added support for `readObject` and `writeObject` in `openfl.net.Socket`
- Improved native font auto-hinting (disabled when `sharpness = 400`)
- Improved performance by dispatching mouse move events more sparingly
- Improved state management between `Stage3D` and display list rendering
- Improved object cleanup when removing children and using DOM rendering
- Improved OpenGL rendering when mask objects are on a half-pixel
- Fixed support for multiple `BitmapData` inputs in a custom shader
- Fixed GL `cacheAsBitmap` and `bitmapData.draw` rendering that uses masks
- Fixed `openfl.net.Socket` to not block while connecting
- Fixed support for `MouseEvent.ROLL_OVER` events when not using `ROLL_OUT`
- Fixed renderer support for `bitmap.opaqueBackground`
- Fixed `FullScreenEvent` to dispatch with the proper boolean value
- Fixed the behavior of `copyColumn` and `copyRow` in `Matrix`
- Fixed a small memory leak when using multiple textures in GL `Tilemap`
- Fixed ability to `preventDefault` on `TextEvent.TEXT_INPUT` events
- Fixed missing dispatch of `TextEvent.TEXT_INPUT` in some cases
- Fixed minor issues in `textField.getFirstCharInParagraph`
- Fixed minor issues in `textField.getParagraphLength`
- Fixed optimizations in `EventDispatcher` if dispatch is re-entrant
- Fixed missing `Event.ADDED_TO_STAGE` event for SWF-based children
- Fixed fullscreen exit event to properly dispatch on HTML5 target
- Fixed minor issues in the behavior of `bitmapData.draw`
- Fixed `-Dtelemetry` to properly enabled advanced-telemetry on Flash
- Fixed `loader.loaderInfo.width` and `height` values when loading bitmaps
- Fixed a regression in setting `stage.color` to 0
- Fixed the orientation of cube textures in Stage3D
- Fixed "JPEG-XR+LZMA" warning to output instead of causing an error


8.3.0 (06/25/2018)
------------------

- Added `tile.blendMode` and `tilemap.tileBlendModeEnabled`
- Added `netStream.dispose()` and improved `netStream.close()` support
- Improved buffer handling for OpenGL `Tilemap` rendering
- Fixed default HTML5 template after Chrome passive event listener change
- Fixed a regression in rendering of `TextFormatAlign.JUSTIFY` text
- Fixed dispatching of `Event.ADDED_TO_STAGE` on document class in NPM builds
- Fixed missing `loader.contentLoaderInfo.bytes` field
- Fixed using `bitmapData.hitTest` against another `BitmapData` object
- Fixed return value of `eventDispatcher.dispatchEvent()` when default is prevented
- Fixed timing issue with multiple texture units in custom OpenGL shaders
- Fixed `MouseEvent.MOUSE_OVER`/`MouseEvent.MOUSE_OUT` to dispatch in each event phase
- Fixed some issues when using `-Dopenfl-power-of-two` textures
- Fixed `stage.color` to mark rendering as dirty when changed
- Fixed `openfl.net.Socket` on HTML5 to allow reading of input later


8.2.2 (06/05/2018)
------------------

- Fixed a regression in the `TextField` input cursor


8.2.1 (06/05/2018)
------------------

- Updated default window color depth to 32-bit (`<window color-depth="16" />` to revert)
- Updated to create a depth buffer by default (`<window depth-buffer="false" />` to revert)
- Improved the performance of little endian `ByteArray` `readFloat`/`readDouble`
- Fixed a regression in the behavior of `textField.getTextFormat`
- Fixed a regression in Stage3D texture uploads on HTML5


8.2.0 (06/01/2018)
------------------

- Updated to Lime 6.4.*
- Updated `file-saverjs` dependency on NPM to `file-saver`
- Updated to avoid `implements Dynamic` since it is being removed in Haxe 4
- Added ES6 modules (as an alternative to the default CommonJS modules)
- Added `openfl.utils.setTimeout` on NPM-based builds
- Added `openfl.utils.Dictionary` for NPM builds
- Added Gzip and Brotli min.js files for NPM builds
- Improved the texture size used for rendering `TextField`
- Improved behavior of `texture.uploadFromBitmapData` when the source is HTML5 canvas
- Improved compilation on AS3 by including `flash.*` versions of OpenFL types
- Improved extern types for NPM builds
- Improved using generated SWF classes with dead-code elimination
- Fixed initialization of the stencil/depth buffers when using Stage3D
- Fixed the behavior of `textField.getTextFormat` to handle some edge cases
- Fixed a regression in software bitmap filters for certain cases
- Fixed cases where HTML5 would dispatch `MOUSE_LEAVE` instead of `RELEASE_OUTSIDE`
- Fixed support for `Vector.<T>` on the AS3 target
- Fixed a possible loop when dispatching `UncaughtErrorEvent` throws an error
- Fixed `Lib.setTimeout` and `Lib.setInterval` to make the last argument optional
- Fixed a possible `null` issue when hit-testing within `Sprite`
- Fixed the default value for `vector.lastIndexOf`
- Fixed some minor issues when forcing power-of-two textures
- Fixed some edge cases in justified text word-wrapping
- Fixed the behavior of the `displayObject.visible` property if it is overridden
- Fixed behavior of setting Stage3D max anisotropy to invalidate less often
- Fixed keyboard shortcuts to move text cursor to work only if selectable is true
- Fixed a regression in the SWF generator when using it from Node.js


8.1.1 (05/17/2018)
------------------

- Fixed minor issues with some ActionScript 3.0 externs


8.1.0 (05/16/2018)
------------------

- Added (initial) support for ActionScript 3.0 as a source language on NPM
- Fixed inconsistencies in mask shape rendering on the Cairo renderer
- Fixed some types and behaviors when using the global "openfl.js" library


8.0.2 (05/11/2018)
------------------

- Updated recommended Haxe release to Haxe 3.4.3 or Haxe 4
- Improved support for pre-processed SWF asset libraries
- Fixed an issue when clearing `filters` on `Bitmap` and `TextField` objects
- Fixed `drawQuads` to support `beginFill` in addition to other fill types
- Fixed the behavior of `Stage3D` scissor to behave better with scaled windows
- Fixed geometry for `drawQuads` on the Flash renderer
- Fixed a regression in the behavior of the enter key on input `TextField`
- Fixed a regression in the behavior of up/down keys in `TextField`
- Fixed the behavior of inherited `colorTransform` values
- Fixed support for `beginFill` with `drawTriangles` on the Cairo renderer
- Fixed the clipping of `Tilemap` bounds on the OpenGL renderer


8.0.1 (05/08/2018)
------------------

- Fixed an issue when filter classes were accessed by the macro context
- Fixed an issue when using custom shaders with `-dce full`
- Fixed bounds calculation when using `lineTo` after using `clear`
- Fixed rendering for `cacheAsBitmap` and `opaqueBackground` together
- Fixed a possible issue using `cacheAsBitmap` and masks together
- Fixed an issue rendering a hardware `cacheAsBitmap` object in software
- Fixed minor issues to improve support for HashLink


8.0.0 (05/04/2018)
------------------

- Deprecated `DOMSprite`, `OpenGLView` and `TileArray`
- Updated to Lime 6.3.*
- Added `DisplayObjectShader`, `GraphicsShader`, `BitmapFilterShader`
- Added `graphics.drawQuads` and `graphics.beginShaderFill`
- Added `DOMElement`, `GraphicsQuadPath` and `GraphicsShaderPath`
- Added `displayObject.shader` and `displayObject.invalidate()`
- Added support for inheritance within `Shader` classes
- Added initial support for `displayObject.cacheAsBitmapMatrix`
- Added missing "NetStream.Seek.Complete" event in `NetStream`
- (Beta) Added `RenderEvent` for custom `DisplayObject` rendering
- Improved the behavior of `PerspectiveProjection` to be more accurate
- Improved `graphics.drawTriangles` to support running in OpenGL
- Improved `cacheAsBitmap` to support OpenGL render-to-texture
- Improved filters to support OpenGL shader-based filters
- Improved `Shader` to support uploading of custom attributes
- Improved `Shader` to support enabling or constant values
- Improved the behavior of `buttonMode` on `MovieClip` objects
- Improved the performance of `openfl.Vector` on native targets
- Improved `Shader` to generate strictly-typed fields
- Improved `Graphics` to upscale only (to prevent reallocation)
- Improved updating of object transform information internally
- Improved behavior of window focus on desktop targets
- Improved the behavior of numpad `ENTER` to be more consistent
- Improved the playback of nested `MovieClip` animations
- Improved the performance of `displayObject.getBounds`
- Improved the handling of inputs to `beginGradientFill`
- Improved support for `byteArray.readObject` and `writeObject`
- Fixed the return type of `BitmapData.fromBytes` on JS
- Fixed missing `password` field in SWF-based `TextField` objects
- Fixed some minor issues in `colorTransform.concat`
- Fixed some incorrect values in `TextField` `scrollV`/`scrollH`
- Fixed use of current `defaultTextFormat` when using `setTextFormat`
- Fixed the behavior of `restrict`/`maxChars` to affect user input only
- Fixed use of `context.resetTransform` for certain browsers
- Fixed support for use of `matrix` and `clipRect` in `bitmapData.draw`
- Fixed some issues in mask support in the OpenGL and Canvas renderers
- Fixed a minor issue in `DisplayObject` event bubbling
- Fixed initialization of socket flags if a socket is lost on IPv6
- Fixed setting `colorTransform` in some `MovieClip` animations
- Fixed some discrepancies in the externs for the OpenFL API
- Fixed an additional render that occurred on some `drawTriangles` calls
- Fixed performance regression in `Tilemap`
- Fixed initialization of some AGAL register values
- Fixed ignoring of up/down key events in single-line `TextField` objects
- Fixed the value of `textWidth`/`textHeight` when not type `INPUT`
- Fixed use of `cacheAsBitmap` on `TextField` objects
- Fixed support for transparent backend in OpenFL preloader class
- Fixed possible errors in HTML parser on text with invalid HTML
- Fixed incorrect bounds when rendering `SimpleButton` on canvas
- Fixed JPEG2 and JPEG3 tag parsing in older SWF versions
- Fixed support for `graphics.drawRect` with negative coordinates
- Fixed an issue where EOF on sockets could close the socket prematurely
- Fixed concatenation of two empty `openfl.Vector` objects


7.1.2 (02/15/2018)
------------------

- Updated to Lime 6.2.*
- Added support for ETC1+ETC1 compressed alpha textures in `Context3D`
- Improved enum values on NPM builds to use `String` values
- Improved `FileReference.save` to work on HTML5
- Improved automatic horizontal scrolling in single-line input `TextField`
- Fixed creation of automatic Docker builds for OpenFL releases
- Fixed conversion from Lime `MouseCursor.RESIZE_NS` to OpenFL `MouseCursor`


7.1.1 (02/09/2018)
------------------

- Improved the rendering of the `TextField` input cursor on HTML5
- Fixed support for `openfl.Vector` when only part of the application is CommonJS
- Fixed a possible crash if no native window is able to be initialized
- Fixed a regression in "swf-loader" support within the NPM tools
- Fixed a minor "unused variable" warning when building NPM tools


7.1.0 (02/07/2018)
------------------

- Updated Lime to 6.1.*
- Added support for `openfl.Vector` on NPM releases
- Improved `TextField` input to work when `textField.selectable == false`
- Improved `UncaughtErrorEvents` to catch closer to the triggered error
- Improved the return value of `Capabilities.os`
- Improved the returned value in `Capabilities.cpuArchitecture` on a simulator
- Improved using `byteArray.length` on NPM releases
- Improved support for old Adreno GPUs and certain Tegra GPUs
- Improved GL depth buffer for `Stage3D` to be enabled by default on NPM builds
- Fixed `ColorMatrixFilter` when using certain dark color values
- Fixed adding mask children when using SWF-based `MovieClip` instances
- Fixed the frequency of `Event.ENTER_FRAME` events on multiple HTML embeds
- Fixed the use of `buttonMode` and custom mouse cursors on multiple embeds
- Fixed `Capabilities.screenResolutionX`/`screenResolutionY` to be scaled
- Fixed `stage.focus` when changing focus calls `stage.focus` again
- Fixed minor type definition issues for TypeScript and NPM-based Haxe code
- Fixed clearing graphics in `shape.graphics` on canvas renderer
- Fixed the `x` and `y` of certain kinds of SWF-based `TextField` instances
- Fixed support for `Context3D.setRenderToTexture` when GLESv3
- Fixed the metrics of `TextField` objects with empty text


7.0.0 (01/15/2018)
------------------

- Updated Lime to 6.0.*
- Added initial release of OpenFL for NPM
- Added TypeScript, ES6 JavaScript and ES5 JavaScript language support
- Added `new Stage` support on NPM builds to initiate content
- Added `sendToURL`, `navigateToURL` and `openfl.utils.*` top-level functions
- Added support for using `URLVariables` with `navigateToURL`
- Added `Font.loadFromBytes`, `Font.loadFromFile` and `Font.loadFromName`
- Added initial implemention of `openfl.utils.AssetManifest`
- Improved performance in GL `BitmapData` upload and changes to bitmap filters
- Improved SWF processing tools to work with Node.js (used in `swf-loader`)
- Improved support for consuming OpenFL as a JavaScript library
- Improved handling of default HTTP timeout if `-Dlime-default-timeout` is set
- Improved `tilemap.removeTile` ignore `null` tiles
- Fixed support for use of many OpenFL classes and methods on Node.js
- Fixed multi-line `TextField` to render cursor on correct line
- Fixed `AssetLibrary.fromManifest` to up-cast if the result is a Lime library
- Fixed `setTextFormat` so it does not remove links, if they exist
- Fixed hit-testing objects when `!sprite.mouseEnabled` with children
- Fixed support for support DOM rendering at runtime (no `-Ddom` required)
- Fixed issue where setting `colorTransform` would not update properly


6.5.3 (12/05/2017)
------------------

- Fixed a regression that caused an immediate runtime error on Flash Player


6.5.2 (12/05/2017)
------------------

- Fixed issue where run script required Lime CFFI before Lime was installed
- Fixed invalidation of `cacheAsBitmap` when `graphics` is dirty
- Fixed a static initialization order issue in Canvas `graphics`
- Fixed circular dependency issues in anticipation of ES5 module support


6.5.1 (11/29/2017)
------------------

- Updated Lime to 5.9.*
- Added support for improved CSS font embedding in Lime 5.9.0
- Fixed support for rendering multiple masking levels in OpenGL masks
- Fixed some issues with rendering masks with `cacheAsBitmap`
- Fixed a possible crash in `TextField` and in `Loader`
- Fixed the height offset when using `context3D.drawToBitmapData`
- Fixed OpenGL rendering for masks with a different parent than the masked object
- Fixed `ColorMatrixFilter` so that values are constrained between 0 and 255
- Fixed a crash error on `textField.getCharBoundaries` when the char is not available


6.5.0 (11/10/2017)
------------------

- Added initial support for OpenGL masking using stencil buffer
- Added missing `ByteArray.loadFromBytes`/`ByteArray.loadFromFile` methods
- Added initial support for switching within font families for `TextField` rendering
- Fixed a regression in `graphics.drawTriangles` support on native
- Fixed a case where `scrollH` updating in `TextField` could be one character off
- Fixed a problem where two `TextField` instances could both receive input at once
- Fixed measurement value of `textField.textHeight` when a field is empty
- Fixed support for `<window color-depth="32" />` for HTML5 template


6.4.0 (11/06/2017)
------------------

- Added initial support for compressed textures for Stage3D
- Added support for `Ctrl`+`C`/`Cmd`+`C` copying from selectable `TextField`
- Added initial auto `textField.scrollH` support on single-line input `TextField`
- Improved `urlRequest.manageCookies` to default to `false` for better CORS behavior
- Improved uncaught error event handling on HTML5
- Improved support for `textField.restrict` and `maxChars`
- Improved support for switching focus to/from multiple TextFields
- Fixed the size of the cursor in `TextField` to be more consistent
- Fixed `mouseEvent.buttonDown` to accurately reflect the state of the left button
- Fixed `FullScreenEvent` to behave more consistently on HTML5
- Fixed the coordinates used for `context3D.drawToBitmapData`


6.3.0 (10/24/2017)
------------------

- Updated Lime to 5.8.*
- Added capture phase support for all `DisplayObject` events
- Added support for `tile.colorTransform` on Flash `Tilemap`
- Added support for `URLRequest` `followRedirects` and `manageCookies`
- Added support for `URLRequest` `idleTimeout` and `userAgent`
- Improved the behavior of `sprite.hitArea` with children
- Improved the `tabEnabled` and mouse focus behavior
- Fixed `TileArray` when `tile.id` does not exist in `Tileset`
- Fixed support for `tile.colorTransform` on OpenGL `Tilemap`
- Fixed the removal of bitmap filters in `MovieClip` animation where needed
- Fixed similar font name resolution to better ignore non-alphabetic characters
- Fixed support for combining bitmap filters with `ColorTransform`
- Fixed support for videos in mobile Safari
- Fixed some issues when using the Java target
- Fixed a regression in HTML5 `openfl.Vector` JSON stringification


6.2.2 (10/12/2017)
------------------

- Fixed support for using static initialization with bitmap filters
- Fixed world transform values when nesting `cacheAsBitmap` objects
- Fixed the behavior of using `tilemap.addTile` multiple times with the same tile
- Fixed the rendering of `Tilemap` using HTML5 -Ddom rendering
- Fixed conversion of SWF assets if a SWF class name is not found


6.2.1 (10/10/2017)
------------------

- Updated Lime to 5.7.*
- Added initial Dockerfile script
- Added initial support for ATF cubemap textures
- Improved native `TextField` rendering to use native text layouts directly
- Improved support for combining characters in native `TextField` rendering
- Improved word-wrapping when the final character in a line is a space
- Improved the performance of `cacheAsBitmap` objects significantly
- Improved `Vector` to support `new Vector<Int>([1,2,3])` initialization
- Fixed incorrect trimming of final line character when "\n" is used
- Fixed the color order of `ColorMatrixFilter` on certain targets
- Fixed the position of `graphics.drawTriangles` shape rendering
- Fixed casting of `Vector<T>` to `Vector<Dynamic>` on C++ target
- Fixed proper serialization of `openfl.Vector` on HTML5
- Fixed setting of `byteArray.position` value if `byteArray.length` is smaller
- Fixed `XMLSocket` to send `DataEvent` based on `String` message boundaries
- Fixed some issues in `textField.setTextFormat`
- Fixed the behavior of `context3D.setStencilActions` on OpenGL
- Fixed minor build issues when using Haxe 4 prerelease builds


6.2.0 (09/26/2017)
------------------

- Added `openfl.utils.Function`
- Added support for `MouseEvent.RELEASE_OUTSIDE`
- Added missing `mouseEvent.isRelatedObjectInaccessible` property
- Changed recommended Haxe version to 3.4.3
- Changed some `Dynamic` values to use Haxe `Any` type (Haxe 3.4+)
- Improved hit testing in `graphics` to support winding rules
- Improved timing of `ProgressEvent.SOCKET_DATA` when using web sockets
- Fixed use of filters on `Bitmap` or `Tilemap` objects
- Fixed hit testing when using `graphics.lineStyle` in some cases
- Fixed support for `graphics.drawTriangles` when omitting optional parameters
- Fixed some cases where display object positions were not updated


6.1.2 (09/13/2017)
------------------

- Fixed regression in color order when processing SWF assets
- Fixed an issue with MovieClip children being removed improperly


6.1.1 (09/12/2017)
------------------

- Added missing `vector.removeAt` method
- Added missing `stage.contentsScaleFactor` property
- Improved the error messages on HTML5
- Fixed the default separator value for `vector.join`
- Fixed support for certain kinds of recursion in `eventDispatcher.dispatchEvent`
- Fixed a regression in dimensions for glow and blur filters
- Fixed the behavior of `tilemap.removeTiles()` with no arguments
- Fixed missing properties on Flash `openfl.text.TextField` extern
- Fixed the default endianness of `Socket` and `XMLSocket`
- Fixed a possible infinite loop in `TextField` layout
- Fixed some issues with `MovieClip` frame scripts that skip frames
- Fixed the behavior of alpha images in `bitmapData.copyPixels`
- Fixed endianness issues in `bitmapData.getPixels` and `bitmapData.setPixels`


6.1.0 (08/25/2017)
------------------

- Added official support for Adobe AIR
- Added initial support for blur, glow and drop shadow filters
- Added `Sound.loadFromFile` for consistency with other asset types
- Added support for setting `Mouse.cursor` to a `lime.ui.MouseCursor` value
- Added initial support for `tile.rect` for custom `Tile` source rectangles
- Improved the (beta) `TileArray` API with support for iterating in a loop
- Improved the (beta) `TileArray` API with a shared `ITile` interface
- Improved the memory used for SWF libraries that use JPEG alpha channels
- Improved `GameInput` to dispatch `DEVICE_ADDED` for pre-existing devices
- Improved code completion support when using `-Dopenfl-dynamic`
- Improved support for winding rules in `graphics.drawPath`
- Fixed multiple issues affecting `Tilemap` behavior and rendering
- Fixed multiple issues affecting `TextField` rendering and layout
- Fixed support for using `blendMode` in `bitmapData.draw`
- Fixed scissor coordinates in Stage3D render-to-texture
- Fixed handling of "rcp" AGAL code in support of Away3D
- Fixed issue when setting `lineStyle` at certain times in vector draw instructions
- Fixed automatic removal of manually added `MovieClip` children
- Fixed missing scroll event when scrolling a `Textfield`
- Fixed possible duplication of property names in generated SWF classes
- Fixed missing `stage` reference on `MovieClip` creation
- Fixed missing `Loader.uncaughtErrorEvents` reference
- Fixed GLSL issue on Raspberry Pi devices


6.0.1 (08/03/2017)
------------------

- Fixed caching in `Bitmap` when there are `BitmapData` changes
- Fixed a regression in GL rendering for `Tilemap`
- Fixed issue where `tileArray.visible` could affect multiple tiles
- Fixed the value of info.level when a NetConnection succeeds


6.0.0 (07/31/2017)
------------------

- Removed `openfl.gl` typedefs (use `lime.graphics.opengl`)
- Removed TypedArray typedefs (use types from `lime.utils.*`)
- Added (beta) custom shader support for most basic `DisplayObject` types
- Added (beta) `TileArray` API for `Tilemap` rendering
- Added support for OpenGL hardware `colorTransform`
- Added initial support for JS/HScript frame scripts with SWF content
- Added initial sound exporting to SWF content bundles
- Added blend mode support for canvas, Cairo, and improved GL support
- Added support for skipping rendering if the stage has not changed
- Added support for `Tilemap` OpenGL `colorTransform` and custom shaders
- Made `openfl.utils.ByteArray` use Lime `System.endianness` by default
- Changed the output directory to not include the build type by default
- Improved the quality of `MovieClip` animation rendering
- Improved SWF content to support `visible`, `blendMode` and `cacheAsBitmap`
- Improved documentation to be in Markdown format instead of HTML
- Improved SWF font name matching if font name has no spaces
- Improved support for SWF custom base classes
- Improved support for WebAssembly builds
- Fixed support for `cacheAsBitmap` on HTML5 -Ddom rendering
- Fixed use of `bitmapData.draw` on high-DPI HTML5 -Ddom rendering
- Fixed an issue with some kinds of UTF8 text input
- Fixed sorting of event listeners to preserve order if priority is equal
- Fixed rendering of `SimpleButton` on HTML5 -Ddom mode
- Fixed use of insecure WebSocket protocol on https:// sites
- Fixed unknown file extension in generated SWF content with some servers
- Fixed rendering of `stage3D.x`/`stage3D.y` when using a scissor
- Fixed caret not rendering on Cairo when `textField.text` is empty
- Fixed rendering issue on Chrome when resizing canvas in -Ddom mode
- Fixed compilation in JavaScript -Dmodular builds


5.1.5 (06/21/2017)
------------------

- Fixed regression where `loader.unload()` set `contentLoaderInfo` to `null`
- Fixed possible build error in URLLoader


5.1.4 (06/20/2017)
------------------

- Deprecated `handler` callbacks in `openfl.utils.Assets.load*` methods
- Improved the leading of embedded SWF fonts on native
- Improved `addChild` to throw an error when adding a `null` child
- Improved loaded asset libraries to register using `loaderURL` as the name
- Improved the behavior of `ExternalInterface` when errors are thrown
- Improved the behavior of mitered lines in vector shapes
- Improved support for the `rcp` command in AGAL
- Fixed the canvas shape renderer to use even/odd winding like Cairo
- Fixed support for `SimpleButton` rendering in regression cases
- Fixed cases where `Loader.content`/`LoaderInfo.content` were not set
- Fixed an incorrect input buffer position in `openfl.net.Socket`
- Fixed `Socket` to report as not connected immediately on `close()`
- Fixed `opaqueBackground` rendering for `Tilemap`
- Fixed dispatching of `HTTPStatusEvent` from `openfl.net.URLLoader`
- Fixed a case where `Capabilities.screenDPI` could have a `null` error


5.1.3 (06/07/2017)
------------------

- Added `lime.text.UTF8String` internally to improve UTF-8 support
- Improved `XMLSocket` to use `Socket` internally for better support
- Improved the performance of -Dopenfl-disable-graphics-upscaling
- Improved sharpness of text when rendering on HTML5 -Ddom
- Improved support for ATF textures in Stage3D
- Improved internal code to reduce recurrent GC activity
- Improved ByteArray to allow conversion (with position) to BytePointer
- Fixed regressions in rendering `SimpleButton` objects
- Fixed some cases of `<font size="" />` in `textField.htmlText`
- Fixed crash when attempting to attach a null `NetStream` to `Video`
- Fixed support for specific cross-origin requests in HTML5 -Ddom
- Fixed support for Stage3D on HTML5 -Ddom
- Fixed support for cacheAsBitmap on HTML5 -Ddom
- Fixed regression in bounds calculation for some display objects
- Fixed setting `Shader.glVertexSource`
- Fixed support for current Haxe development builds


5.1.2 (05/23/2017)
------------------

- Revert wildcard Lime dependency until it is more stable
- Fixed deprecation of DOMSprite and OpenGLView
- Fixed cacheAsBitmap when making certain visual changes


5.1.1 (05/20/2017)
------------------

- Fixed regression causing incorrect internal bounds calculation
- Fixed an issue compiling `openfl display flash` output
- Fixed regression in path resolution for SWF library handler tools


5.1.0 (05/19/2017)
------------------

- Updated for Lime 5
- Added openfl.text.StaticText (used in SWF assets)
- Added openfl.display.AVM1Movie for better compatibility with Flash
- Added initial support for DisplayObject cacheAsBitmap
- Added support for DisplayObject colorTransform using cacheAsBitmap
- Added support for graphicsPath.cubicCurveTo
- Improved support for graphics.readGraphicsData/drawGraphicsData
- Improved behavior of Stage3D mipmap filtering
- Deprecated openfl.gl.\* types (use lime.graphics.opengl.\*)
- Deprecated openfl.utils.\* typed arrays (use lime.utils.\*)
- Fixed clipping in graphics.cubicCurveTo
- Fixed an issue compiling the output of `openfl display`
- Fixed support for `<window always-on-top="true" />` in template
- Fixed support for synchronous BitmapData.fromBytes on native
- Fixed support for Stage3D on HTML5 DOM target


5.0.0 (05/04/2017)
------------------

- Removed old preloader support (use new preloader format)
- Removed callback in BitmapData.fromBase64 (use .loadFromBase64)
- Removed callback in BitmapData.fromBytes (use .loadFromBytes)
- Removed callbacks in BitmapData.fromFile (use .loadFromFile)
- Removed unused parameter in sound.loadCompressedDataFromByteArray
- Removed openfl.embed support in HTML template (use lime.embed)
- Removed bundled import of asset classes (use openfl.utils.\*)
- Added initial support for compressed Stage3D textures
- Added initial support for Adobe Texture Format in Stage3D
- Added support for GraphicsTrianglePath
- Added support for graphics.drawRoundRectComplex
- Added support for MovieClip.isPlaying
- Added capture phase to Event.ADDED and Event.REMOVED_FROM_STAGE
- Improved alignment and layout grouping in TextField
- Improved the behavior of GraphicsPath
- Improved openfl.display.Shader to optimize better in JavaScript
- Improved behavior of bitmapData.drawWithQuality using StageQuality.LOW
- Improved the behavior of inherited blend modes
- Improved the behavior of Stage3D mipmap filter smoothing
- Improved the way uncaught errors are reported on iOS
- Improved ByteArray to convert to a DataPointer with position preserved
- Improved performance of byteArray.writeFloat when LITTLE_ENDIAN
- Improved vector.toString on Flash to be consistent with other targets
- Improved Vector.reverse to have the correct return type
- Fixed conversion of null openfl.Vector to String
- Fixed inclusion of alpha images in SWF exporter tool
- Fixed some cases where width or height of a Shape was incorrect
- Fixed performance regression when using Stage3D in release
- Fixed binary size of SWF tools to support older Neko releases
- Fixed an issue using Dictionary in some circumstances on HTML5
- Fixed code completion issue when referencing RenderSession
- Fixed static initialization order of CFFI methods


4.9.2 (03/28/2017)
------------------

- Implemented Context3D.drawToBitmapData
- Improved support for embedded SWF libraries on Flash
- Fixed a regression in render-to-texture support with Context3D
- Fixed a minor issue when using OpenFL with Raspberry Pi
- Fixed support for Assets.getBitmapData from a SWF library
- Fixed support for Sound.loadPCMFromByteArray


4.9.1 (03/17/2017)
------------------

- Updated additional classes to build for release
- Fixed a performance regression in Cairo TextField rendering
- Fixed VertexBuffer3D uploadFromVector to generate less GC activity
- Fixed double loading of SWFLite data


4.9.0 (03/15/2017)
------------------

- Updated for Lime 4
- Added initial support for `openfl process` for SWF-based assets
- Added support for loading generated SWFLite bundles in Loader
- Added support for multiple HTML5 embeds on the same page
- Added support for loaderInfo.parameters through the HTML5 embed
- Added support for TextField restrict and maxChars
- Added support for Float-based keys in Dictionary
- Added a hack to add stroke support for TextField
- Improved support for Lime asset manifests in SWF library
- Improved template behavior to work if Lime is included before OpenFL
- Improved the behavior of TextField setTextFormat/replaceText
- Improved support for String-based messages in HTML5 Socket
- Improved support for non-smoothed bitmapData in SWF libraries
- Improved "missing font" warning to only occur once per font name
- Improved "asset not found" warnings to throw errors
- Improved animated mask support in MovieClip
- Fixed support for embedded SWF libraries on Flash
- Fixed the array count calculation in AGAL to GLSL conversion
- Fixed support for CubeTexture in Stage3D renderToTexture
- Fixed the reset position after using byteArray.uncompress
- Fixed a type-cast error when retrieving a missing MovieClip asset
- Fixed a possible bug when rendering an object with no parent
- Fixed wrongful error on Stage3D viewport on OS X
- Fixed cases where stage3D x/y is set before a backbuffer is created
- Fixed support for GL context loss


4.8.1 (02/15/2017)
------------------

- Implemented sound.loadPCMFromByteArray
- Improved behavior of sound.loadCompressedDataFromByteArray
- Fixed version check when running `openfl upgrade`
- Fixed loading cross-domain images on HTML5 without using CORS
- Fixed regressions caused by non-rounded Cairo TextField rendering


4.8.0 (02/13/2017)
------------------

- Added Tile originX/originY
- Added support for Stage3D CubeTexture
- Added `dictionary.each()` to iterate through values
- Added anisotropic filtering modes to Stage3D
- Added initial support for links in TextField
- Disabled pixel rounding by default (fixes flicker issues)
- Improved the quality of the AGALMiniAssembler port
- Improved support for TextField on HTML5 -Ddom
- Improved ExternalInterface to support closures on HTML5
- Improved Loader to better support URLRequest parameters
- Fixed the behavior of bitmapData.hitTest alpha threshold values
- Fixed issue where Matrix3D did not clone data in the constructor
- Fixed Stage3D depth clear when depth mask is disabled
- Fixed the behavior of Stage3D mipmapping
- Fixed hit testing behavior when Bitmap has a scrollRect
- Fixed regressions in Haxe Scout support
- Fixed sync between Flash Tilemap rendering and other DisplayObjects
- Fixed issue with incorrect GLSL version on AGAL converted shaders
- Fixed support for AVM1Movie in SWF library on Flash target
- Fixed culling on when using Stage3D render-to-texture
- Fixed default filename in FileReference dialogs
- Fixed support for multiple filters on the same object
- Fixed shape.graphics line paths in some instances


4.7.3 (01/26/2017)
------------------

- Improved Capabilities to more closely approximate Flash's behavior
- Improved the density of projects targeting HTML5 with high DPI
- Fixed a regression in the calculation of textField.textWidth
- Fixed ExternalInterface.available to return false on native
- Fixed the visibility of hit-testing on HTML5


4.7.2 (01/25/2017)
------------------

- Fixed incorrect casing (fullscreenWidth should be fullScreenWidth)


4.7.1 (01/25/2017)
------------------

- Improved stage ACTIVATE/DEACTIVATE to be more consistent with Flash
- Improved code completion on the Flash target when using FlashDevelop
- Improved the code output size when targeting HTML5
- Fixed hiding of stack trace when errors occur in a custom preloader
- Fixed possible cases where stage.x/y and other transforms could be changed
- Fixed support for scale and letterboxing on native targets
- Fixed use of scaleX/scaleY when dead-code elimination is enabled


4.7.0 (01/24/2017)
------------------

- Added support for high-DPI HTML5 output
- Added BitmapData.loadFromBase64/loadFromBytes/loadFromFile
- Added handling for UP/DOWN/HOME/END keyboard shortcuts in TextField
- Added stage.fullscreenWidth/fullscreenHeight
- Added support for Lime 3.7 simulated preloader progress
- Improved selection of multi-line text in TextField
- Improved the behavior of bitmapData.paletteMap
- Improved text measurement for HTML5 input TextField
- Improved sharpness of HTML5 vector shape rendering
- Deprecated async callbacks in BitmapData.fromBase64/fromBytes/fromFile
- Fixed support for the "rect" argument in bitmapData.encode
- Fixed use of textField.setTextFormat when text is empty
- Fixed support for openfl.printing.PrintJob on Flash Player
- Fixed support for SWF-based assets on iOS and Flash
- Fixed use of deprecated NMEPreloader class
- Fixed use of font names on HTML5 that may already be quoted


4.6.0 (01/20/2017)
------------------

- Added (initial) support for openfl.printing.PrintJob on HTML5
- Added a stub for stage.softKeyboardRect to fix compilation
- Made stageWidth and stageHeight read-only on Flash target
- Updated AGALMiniAssembler to a newer release from the Gaming SDK
- Improved rendering for multi-line text selections
- Changed the default font hint style to something more subtle
- Fixed some cases where textField.getCharIndex would work improperly
- Fixed issues where tile.rotation resulted in flipped objects
- Fixed problems with scaleX, scaleY and rotation interacting improperly


4.5.3 (01/16/2017)
------------------

- Updated for Lime 3.6
- Updated AGALMiniAssembler to a fresh port of Adobe's last release
- Added missing Event.FRAME_CONSTRUCTED event
- Added `Dictionary<Object, Object>` support
- Improved support for textField.setTextFormat
- Updated preloader to use Event.UNLOAD instead of Event.COMPLETE to unload
- Updated SWFLite library to preload with the parent application
- Fixed support for slashes in SharedObject names
- Fixed support for preventing default on keyboard events
- Fixed a regression in displaying stack traces on crash errors
- Fixed text measurement on IE 11
- Fixed return value when scaleX or scaleY is negative
- Fixed issues where `new ByteArray` may have values other than zero
- Fixed an issue with SWFLite assets when using the "generate" option
- Fixed a possible null crash when updating object transforms
- Fixed support for garbage collecting Sound when SoundChannel is finished
- Fixed problems with using textField.appendText
- Fixed the default template for HTML5 when multiple projects are embedded
- Fixed wrong colors when values were larger than expected
- Fixed an issue with needing clearRect on CocoonJS


4.5.2 (12/19/2016)
------------------

- Added sprite.dropTarget
- Improved dispatch of stage ACTIVATE/DEACTIVATE on desktop
- Fixed issues related to @:bitmap, @:file and @:sound
- Fixed issues when marking SWF libraries as embedded
- Fixed an error when compiling to HTML5 -Ddom


4.5.1 (12/16/2016)
------------------

- Revised the custom preloader system to use an ordinary Sprite
- Preloader Sprites now receives PROGRESS events and a cancelable COMPLETE
- Improved SWF-based assets to use self-contained asset libraries
- Removed support for `new Vector<T> ([])` as it breaks on C++
- Improved C++ performance on debug builds, added -Dopenfl-debug
- Fixed support for custom preloaders on the Flash target
- Fixed issues with hit testing on scaled vector graphics
- Fixed hit testing for Video objects and some other hit test issues
- Fixed support for centered SWF-based text
- Fixed file-type detection in Loader when using a query string
- Fixed support for single-pass custom shader filters
- Fixed the initial scale for high DPI windows on OpenGL rendering
- Fixed the position of touch events on high DPI windows
- Fixed creation of framebuffers if filters are not used
- Fixed a regression in shape.graphics quality


4.5.0 (12/07/2016)
------------------

- Merged the "swf" library into OpenFL
- Enabled "strict mode" by default (MovieClip and Event are not Dynamic)
- Context3D is now automatically initialized on OpenGL targets
- Added tools for support of SWF assets
- Added core support for SWF-based symbols
- Added performance optimizations for SWF-based bitmaps
- Added optimizations when objects are re-used during timeline animation
- Added support for custom Haxe base classes from Adobe Animate
- Added support for the `visible` property from Adobe Animate
- Added support for input TextFields from Adobe Animate
- Added support for dynamic child access using -Dopenfl-dynamic
- Added bitmapData.disposeImage() to reduce memory use (beta)
- Added bitmapData.readable for GPU-only BitmapData (beta)
- Added BitmapData.fromTexture() for render-to-texture (experimental)
- Added framebuffer-based bitmapData.draw and fillRect (experimental)
- Added stage.showDefaultContextMenu and implemented for HTML5
- Added a 32 SoundChannel limit (similar to Flash) for better performance
- Added `new Vector([1, 2, 3])` (to approximate `<Vector>[1, 2, 3]`)
- Added initial support for runtime JS script loading
- Added "select all" keyboard shortcut support to TextField
- Added initial support for BlurFilter
- Added support for filters on display object containers
- Updated openfl.Lib.getURL use lime.system.System.openURL
- Updated openfl.net.URLLoader to use lime.net.HTTPRequest
- Updated tilemap width/height to behave similar to TextField
- Improved the behavior of SWF-based library preloading
- Improved SWF class generation to use more exact types
- Improved the behavior of displayObject.loaderInfo
- Improved the behavior of premultiplied alpha on HTML5
- Improved the performance of -Ddom when using canvas-based bitmaps
- Improved support for UncaughtErrorEvents
- Fixed the calculation of textField.bounds
- Fixed an issue in Stage3D that caused flickering in Away3D samples
- Fixed the position of shape.graphics when using bitmapData.draw
- Fixed hit testing for scaled shape.graphics on HTML5
- Fixed repeated dispatching of Event.CONTEXT3D_CREATE
- Fixed support for Stage3D empty textures
- Fixed an issue with document classes extending starling.display.Sprite
- Fixed hit testing on bitmapFill shapes
- Fixed an issue with keyboard shortcut support on TextField for macOS
- Fixed the size of video playback on WebGL
- Fixed hitting the enter key on a single-line TextField
- Fixed optional argument in bitmapData.encode
- Fixed behavior of the border property on SWF-based TextFields
- Fixed support for copy-and-paste on HTML5
- Fixed a crash issue when using Stage3D shaders on macOS
- Fixed the behavior of textField width/height when scaled
- Fixed ByteArray.writeFloat on Neko
- Fixed a minor issue when removing event listeners while dispatching
- Fixed some glyphs that disappeared when using textField.htmlText
- Fixed an issue that could cause textFields to disappear when scaled
- Fixed support for using Class as a key type for openfl.utils.Dictionary
- Fixed support for scaled shape.graphics on -Ddom
- Fixed the position of shape.graphics on -Ddom
- Fixed support for SimpleButton on -Ddom
- Fixed some issues with TextField on -Ddom
- Fixed support for scrollRect on -Ddom
- Fixed sprite.visible support on -Ddom
- Fixed hiding of mask objects on -Ddom


4.4.1 (11/01/2016)
------------------

- Added support for the "ignoresampler" AGAL sampler hint
- Improved the behavior of context3D.setSamplerState
- Minor change to better support Lime `onPreloadComplete` event
- Fixed visibility of TextField cursor on a final blank line
- Fixed a possible null error in EventDispatcher
- Fixed support for -Dmodular


4.4.0 (10/31/2016)
------------------

- Added initial support for modular HTML5 builds (generates separate openfl.js)
- Added initial support for VideoTexture in HTML5 Stage3D
- Added initial high-DPI support for HTML5
- Added an error when using a non-matching Lime version
- Updated several fields with typed values for better performance
- Updated event.target and event.currentTarget to be IEventDispatcher
- Updated shaders to use premultiplied alpha blend mode by default
- Improved behavior of non-renderable TextFields
- Improved support for mipmapping in Stage3D Texture
- Improved the behavior of graphics.drawTriangles
- Improved re-entrant behavior in EventDispatcher
- Improved removeEventListener when called during the same event dispatch
- Improved premultiplied alpha in Stage3D textures
- Improved the preloader system (deprecated NMEPreloader)
- Fixed support for smoothing within sprite.graphics
- Fixed dead-code-elimination when using a static main entry point
- Fixed dispatch of Context3D creation error where Stage3D is not supported
- Fixed sound.length on HTML5
- Fixed support for using the same listener with multiple event phases
- Fixed some issues with event bubbling
- Fixed some issues with TextField caret positioning
- Fixed BIG_ENDIAN support in ByteArray
- Fixed use of ColorMatrixFilter on Flash
- Fixed some issues with -Ddom OpenGL context creation


4.3.1 (10/13/2016)
------------------

- Added basic support for bitmapData.perlinNoise
- Added initial support for `<textformat>` in TextField htmlText
- Improved the behavior of premultiplied alpha on HTML5
- Optimized addChild/addChildAt if child remains at the same depth
- Optimized conversion of Image to Canvas in some cases
- Fixed an issue with cached scissor rectangles in Stage3D
- Fixed htmlText parsing when attributes use single quotes
- Fixed a rendering issue where changing text format could omit one letter
- Fixed the default GL min filter value for Stage3D samplers
- Fixed an GL error caused by switching Stage3D and display list shaders


4.3.0 (10/10/2016)
------------------

- Added support for ColorMatrixFilter and ConvolutionFilter
- Added support for custom shaders with additional uniforms/samplers
- Added ByteArray.fromFile and improved conversion from null values
- Added support for rounding coordinates in the GL renderer
- Updated Sound to rely only on lime.sound.AudioSource
- Updated Capabilities.language to use lime.system.Locale
- Updated HTML5 templates for favicon support
- Updated Flash web template to enable Stage3D support
- Improved the behavior of displayAsPassword input text
- Improved the behavior of Tile rotation
- Improved Graphics to be more efficient with garbage collection
- Improved the behavior of touch events
- Improved use of "-lib openfl" from plain HXML
- Implemented hitTestPoint with shapeFlag
- Fixed width and height values when scaleX or scaleY is negative
- Fixed set of stageX and stageY when dispatching a custom MouseEvent
- Fixed Tilemap smoothing on Flash
- Fixed TextField auto-size remaining too small and cropping text
- Fixed the return value of Multitouch.supportsTouchEvents on macOS
- Fixed retained references after changing stage.focus
- Fixed the "target" field of mouse wheel events
- Fixed unregistration of sound channels when complete
- Fixed display of TextField caret when no text has been entered yet
- Fixed support for AGAL shader sampler states
- Fixed drawTriangles support for HTML5
- Fixed rendering of Graphics with negative scale values
- Fixed Assets.loadBytes to always return a lime.app.Future
- Fixed the behavior of -Dopenfl-disable-graphics-upscaling
- Fixed Tilemap width/height to reflect the scaled value
- Fixed some issues with scaled Cairo and Canvas Tilemap rendering
- Fixed soundChannel.position on native platforms
- Fixed support for `openfl create <lib>`


4.2.0 (09/19/2016)
------------------

- Rewrote support for scrollRect
- Added support for disabling smoothing using StageQuality.LOW
- Added initial changes to support the C# target
- Added support for ROLL_OVER/ROLL_OUT events
- Added tileset.clone
- Implemented support for opaqueBackground
- Cleaned up the renderer with GC optimizations
- Updated Capabilities.language to use lime.system.Locale
- Updated iOS templates for Xcode 8
- Improved Tilemap rendering and consistency
- Improved support for high-DPI windowing
- Improved support for disabled smoothing throughout the renderer
- Improved the behavior of MOUSE_OVER/MOUSE_OUT events
- Improved the removal of items from the openfl.Assets cache
- Improved stage.focus when the object of focus has been removed
- Improved bitmap.bitmapData to set smoothing to false (like Flash)
- Improved Utils3D.projectVectors
- Fixed bitmapData.draw when using colorTransform on canvas
- Fixed coordinate calculation for some off-stage objects
- Fixed an issue when resizing object vectors


4.1.0 (08/29/2016)
------------------

- Added new Stage3D code migrated from the (now defunct) PlayScript project
- Added support for ENTER_FRAME, EXIT_FRAME and RENDER if not on the stage
- Added openfl.ui.MouseCursor and Mouse.cursor support
- Made minor changes to read-only getter properties to reduce code
- Added to/from UInt conversion for standard enum types
- Added duration to HTML5 NetStream onMetaData object
- Added vector.insertAt
- Added dictionary.exists
- Improved stroking in graphics API
- Improved openfl.Vector for better accuracy/performance
- Fixed the order of ADDED and ADDED_TO_STAGE events
- Fixed the behavior of vector.concat with no arguments
- Fixed netStream.seek on HTML5
- Fixed Capabilities.screenResolutionY
- Fixed an issue with HTML5 shape positioning


4.0.3 (07/27/2016)
------------------

- Added openfl.media.SoundMixer
- Added Utils3D.projectVectors
- Added sprite.stopAllMovieClips
- Added bitmapData.drawWithQuality
- Added some support for graphics.readGraphicsData
- Improved support for Matrix3D appendRotation/prependRotation
- Fixed a crash regression on current-generation Android devices


4.0.2 (07/22/2016)
------------------

- Improved the behavior of Tilemap on the GL renderer
- Improved the behavior of stage focus events when leaving the window
- Fixed support for ByteArray deflate/inflate
- Fixed support for increasing ByteArray size using array access
- Fixed an issue where netStream.time was not updated on HTML5 video


4.0.1 (07/20/2016)
------------------

- Added mixing of tilesets in Tilemap, removed TilemapLayer
- Added support for tile.alpha and tile.visible in Tilemap
- Added dictionary.remove to allow deletion of keys
- Implemented Tilemap support in Cairo and DOM renderers
- Added -Dopenfl-disable-graphics-upscaling
- Updated extern enum types for Flash and native
- Minor fix to GL masking


4.0.0 (07/08/2016)
------------------

- Rewrote the OpenGL renderer for simplicity and performance
- Implemented WebGL as the default on HTML5, -Dcanvas/-Ddom still available
- Implemented upscaling in openfl.display.Graphics for better visual quality
- Committed to official support of Stage3D, initial work to conform to API
- Reduced the memory use of off-screen display list objects
- Removed the legacy OpenFL 2.x backend
- Added support for letterboxing when window.resizable = false on mobile
- Added improved Tilemap support, currently in beta
- Added Event.EXIT_FRAME and Event.FULLSCREEN events
- Added m4a support to HTML5
- Added support for ShaderFilter on Bitmap, TextField and Tilemap
- Updated the Tilemap API with scale, rotation and transform support
- Updated the BitmapData class to better handle WebGL
- Improved support for textField.htmlText
- Improved support for scrollRects
- Improved the behavior of SimpleButton events and alpha
- Improved code completion support
- Fixed the default Windows serif bold font path
- Fixed issues with bitmapData draw and copyPixels
- Many other minor fixes


3.6.1 (03/28/2016)
------------------

- Updated for Haxe 3.3.0
- Updated for Lime 2.9.1
- Improved Tilemap for standard support across all renderers
- Merged latest improvements to Stage3D compatibility
- Merged latest console renderer improvements
- Improved the behavior of sprite.hitArea
- Improved stageWidth/stageHeight to update after fullscreen
- Reduced the standard output size of HTML5 builds
- Fixed issues compiling for Flash
- Fixed assignment of Loader.contentType
- Fixed some minor crash issues with cacheAsBitmap
- Added textField.length (legacy)
- Fixed an issue with SystemPath (legacy)


3.6.0 (01/22/2016)
------------------

- Moved to a standard abstract enum style for all core enums
- Moved to inlining on all core constant values (for Haxe 3.3)
- Moved to no-inlining on all core methods (reflection support)
- Standardized the signature of Graphics to be more consistent
- Added support for using a custom backends with an external target
- Added a COMPLETE event to FileReference when choosing a file
- Added TextFormatAlign START and END support to TextField
- Added color offset support to native drawTiles
- Improved the handling of stage.displayState on window changes
- Improved how core externs are imported to not require a macro
- Improved the behavior of CLICK to occur only on the same target object
- Improved the behavior of SimpleButton to ignore "drag over" actions
- Improved support for custom backends that do not use Lime
- Improved the behavior of BitmapData.threshold
- Improved how video width and height are calculated on HTML5
- Improved handling of pixel format for Stage3D
- Fixed the behavior of byteArray.bytesAvailable
- Fixed the extern for PNGEncoderOptions on Flash
- Fixed a possible crash when editing TextField htmlText
- Fixed a crash when using an empty net stream in Video
- Fixed a crash when using graphics.copyFrom with an empty target object
- Fixed some minor issues in URLLoader


3.5.3 (12/16/2015)
------------------

- Improved the extern definitions for Flash
- Moved fullscreen / back button key shortcut behaviors to Lime
- Retained canvas as default HTML5 renderer on current Lime
- Improved look-up for default iOS font paths
- Minor compile fixes


3.5.2 (12/11/2015)
------------------

- Formalized the extern classes more, fixed some Flash behaviors
- Improved the standard HTML5 template for `<window resizable="false" />`
- Fixed the use of binary request data in HTML5 URLLoaders
- Improved compatibility for ByteArrayData (legacy)


3.5.1 (12/09/2015)
------------------

- Improved the behavior of GameInput.getDeviceAt
- Updated GameInputDevice.id to be a GUID, not an internal index value
- Fixed a minor issue in ApplicationDomain.getDefinition
- Fixed "haxelib run openfl setup" when Lime is not installed


3.5.0 (12/07/2015)
------------------

- ByteArray is now abstract -- supports array access and to/from Bytes
- Improved openfl.utils.Object to support array access and for loops
- The Haxe externs for Flash target classes are now integrated/unified
- Multiple inconsistencies with Flash have been resolved
- Implemented initial support for sprite.hitArea
- Re-wrote SimpleButton with more accurate API support
- Repeated SharedObject "get" calls now return the same instance
- Minor improvements to the Stage3D compatibility layer
- Fixed incorrect hit testing with touch events
- Fixed a premature start in projects that use only SWF libraries
- Fixed a regression with graphics.cubicCurveTo support
- Fixed the Tilesheet bounds calculation when TILE_TRANS_2x2 is used
- -Dtelemetry now enables HxScout support on Neko as well
- Ported behavior from legacy for native XMLSocket support


3.4.0 (10/28/2015)
------------------

- Fixed behavior of fillRect without alpha on non-transparent bitmapData
- Fixed behavior of getColorBoundsRect on non-transparent bitmapData
- Fixed red/blue color regression in some instances
- Fixed transforms when using bitmapData.draw
- Fixed support for Lime window scale (used on Mac retina)
- Fixed a crash in Cairo rendering for near-zero dimensions
- Fixed a null rect issue in OpenGL graphics drawTiles
- Fixed access to System.totalMemory on HTML5
- Fixed reference for default Noto Android font
- Minor fixes for better scrollRect support


3.3.9 (10/15/2015)
------------------

- Preliminary support for custom DisplayObject shaders and filters on GL
- Added support for netStream.close on HTML5
- Fixed an issue where URLLoader would fail when there is no return data
- Fixed an issue using bitmapData.fillRect and an invisible fill color
- Fixed an issue with invisible images appearing on hit testing
- Fixed native URLLoader requests to follow HTTP redirects
- Fixed an issue with remote Loader requests on native


3.3.8 (10/05/2015)
------------------

- Updated for new Lime Joystick support
- Updated to allow SWFLite frame-rate independent MovieClips
- Added MovieClip addFrameScript
- Improved the behavior of SimpleButton
- Improved the behavior of getObjectsUnderPoint


3.3.7 (10/02/2015)
------------------

- Added support for object.FirstChild.SecondChild dynamic reference
- Added FullScreenEvent for when the fullscreen status changes
- Added minor tweaks to support Apple tvOS
- Removed JoystickEvent (still available on legacy)
- Improved the behavior of colorTransform concat
- Improved openfl.utils.Object for better compatibility
- Fixed a regression in reading values for graphics.lineBitmapStyle
- Fixed displayObject mouseX/mouseY values when object not on stage
- Fixed an edge case with bitmapData.getColorBoundsRect for 0 alpha
- Fixed the position offset in graphics drawTiles on HTML5


3.3.6 (09/23/2015)
------------------

- Updated for Lime 2.6.5 changes
- Changed gradient style to use Array<Int> for ratio, not Float
- Improved quality of joint style for closed paths
- Fixed use of deprecated Assets.load syntax (without using futures)


3.3.5 (09/21/2015)
------------------

- Improved support for native URLLoader binary data
- Improved support for native URLLoader GET/POST
- Improved hit testing against certain invisible shapes
- Added a "resolve" method to MovieClip to improve dynamic use
- Fixed some issues with improper positioning of Graphics
- Reduced "unreachable code" warnings in Firefox
- Fixed alpha blending on iOS


3.3.4 (09/19/2015)
------------------

- Improved the calculation of object bounds
- Improved the quality of OpenGL scrollRect support
- Added auto-saving of SharedObject instances on exit
- Improved bounds calculations when using a miter joint
- Improved support for TextField wordWrap
- Fixed cases where invisible shapes took rendering time
- Fixed support for lineStyle widths of zero
- Added missing methods and properties for openfl.net.SharedObject
- Added Lime 2 accelerometer compatibility
- Integrated new improvements to the Stage3D context
- Added bounds calculation to drawTiles calls
- Added support for colorTransform when using bitmapData.draw
- Improved drawTiles on HTML5 to avoid an intermediate canvas element
- Fixed some strange issues that occurred with invisible Graphics
- Fixed an issue that prevented SWF assets from working on Flash
- Made the Android back button move to background by default
- Fixed a minor issue in TextField.getLineIndexAtPoint
- Fixed a minor issue in TextField.getCharIndexAtPoint
- Fixed issues that caused BitmapData to cache pixels too long
- Fixed sound transform balance on HTML5 (some browsers)
- Improved the Event.ADDED/REMOVED events
- Began to implement a new "Tilemap" API
- Reduced allocations made in the Graphics and TextField classes


3.3.3 (09/08/2015)
------------------

- Updated the DisplayObject matrix transform code
- Improved openfl.Assets load calls to return Futures
- Updated for the current Lime release
- Improved URI support in the Socket implementation
- Improved support for ctrlKey/controlKey in KeyboardEvent
- Fixed black OpenGL textures on some devices
- Implemented Capabilities.totalMemory
- Added guards against potential null references (legacy)


3.3.2 (08/26/2015)
------------------

- Renamed bitmapData.__image to image, made it public
- Added FileReference and FileReferenceList
- Added proper shapeFlag support for graphic hit test
- Added bitmapData.compare
- Added clipRect support in bitmapData.draw
- Improved hit testing of masked objects
- Reduced allocations made in graphics render
- Fixed bounds check when object is not visible
- Fixed return value of displayObject.globalToLocal
- Fixed URLLoader to return on the correct thread
- Fixed render update handling in transform.colorTransform
- Fixed calculation of textHeight with negative leading
- Fixed bitmapData.getColorBoundsRect
- Fixed support for scrollRect on bitmaps
- Fixed support for -Dtelemetry builds
- Fixed some issues when setting transform.matrix
- Fixed some issues with scrollRect
- Fixed regression in disabling smoothing on Firefox
- Fixed canvas mask support for drawRoundRect
- Fixed Event.ADDED_TO_STAGE order (legacy)
- Fixed missing callback in Assets.loadLibrary (legacy)


3.3.1 (08/20/2015)
------------------

- Added support for multiple windows
- Updated for Lime 2.6
- Made continued improvements to the TextField implementation
- Improved the rendering of pixel-based fonts
- Fixed edge cases in text selection and replacement
- Fixed support for multiple input text fields
- Improved support for tabEnabled and stage.focus
- Improved support for DOM input text
- Restored SharedObject support
- Added stage.application and OpenFL Application/Window classes
- Improved hit testing for Graphics shapes
- Made the DEACTIVATE event more consistent when exiting
- Fixed support for eventDispatcher.hasEventListener in some cases


3.3.0 (08/13/2015)
------------------

- Brand-new, heavily improved TextField implementation
- Greatly increased the accuracy of TextField rendering
- Implemented all missing TextField methods
- Added text input support for native
- Added openfl.desktop.Clipboard
- Improved hit test support
- Reduced allocations for better GC (thanks HxScout!)
- Made final classes @:final to improve consistency
- Added support for bitmapData.hitTest
- Added support for graphics.drawGraphicsData
- Added support for <config:hxtelemetry port="" allocations="" />
- Added stage.window for access to the parent Lime window
- Implemented Capabilities screenResolutionX/screenResolutionY
- Improved default font handling on Linux
- Fixed event.target for manual dispatchEvent calls
- Fixed local Loader/URLLoader calls that have GET parameters
- Fixed support for Font.enumerateFonts


3.2.2 (07/23/2015)
------------------

- Improved the accuracy of bitmapData.threshold
- Minor improvements to Cairo rendering
- Fixed an issue where Bitmap objects could stop scaling
- Fixed possible infinite event dispatch loop


3.2.1 (07/22/2015)
------------------

- Updated OpenGLView.isSupported to report false in single canvas mode
- Fixed a memory leak when using _sans, _serif and _typewriter fonts
- Fixed possible black texture issue on some platforms
- Fixed regression in bitmapData.draw


3.2.0 (07/21/2015)
------------------

- Moved BitmapData to premultiplied BGRA instead of unmultiplied RGBA
- Drastically improved performance of bitmapData.draw
- Reverted scrollRect/transform change from 3.1.2
- Improved support for both local/remote assets in Loader/URLLoader


3.1.4 (07/17/2015)
------------------

- Updated for Lime 2.5 support
- Changed bitmapData.draw to use Cairo/canvas instead of GL.readPixels
- Improved support for GameInput APIs
- Fixed some regressions in world matrix transform calculation
- Made minor improvements to Cairo text leading
- Fixed an issue with repeated bitmapData.draw calls using a matrix
- Fixed a bug that could occur when using <library preload="true" />


3.1.3 (07/13/2015)
------------------

- Added support for bitmapData.scroll
- Updated to support newer openfl-samples
- Updated to include a default project icon
- Fixed a regression in bitmapData.draw
- Improved Assets.load* to share one background thread (legacy)


3.1.2 (07/09/2015)
------------------

- Improved Assets.load* to be asynchronous on native platforms
- Improved URLLoader to be asynchronous on native platforms
- Improved Loader to be asynchronous on native platforms
- Improved scrollRect support in canvas and GL renderers
- Fixed TextField bounds calculations in the Cairo renderer
- Fixed over-multiplication of text in the Cairo renderer
- Improved Loader to not be picky about file extensions (legacy)
- Fixed support for hxscout (legacy)


3.1.1 (07/02/2015)
------------------

- Improved the behavior of EventDispatcher
- Changed relevant TextFormat values to be Int, not Float
- Improved support for TextField leading values
- Improved multi-touch support on desktop targets
- Improved support for using NEAREST filter mode in Stage3D
- Fixed rendering when TextField autoSize increases the width
- Fixed some issues that occurred with too-large alpha values
- Fixed support for sound.length on native targets
- Fixed support for keyboardEvent.keyLocation


3.1.0 (06/08/2015)
------------------

- Enabled Cairo graphics in GL mode by default
- Added initial hooks for Haxe telemetry (hxscout)
- Fixed bug in image premultiplication
- Fixed black textures when mixing Cairo with OpenGL
- Fixed crash in HTML5 when using sparse graphics


3.0.8 (05/31/2015)
------------------

- Guard hybrid Cairo + GL behavior behind #if cairo_graphics for now


3.0.7 (05/30/2015)
------------------

- Added hybrid Cairo + GL renderer support for native
- Switched to use canvas graphics when targeting WebGL/HTML5
- Many improvements to the Cairo renderer, improved canvas rendering
- Improved GL blend mode support
- Improved support for scrollRect
- Added stage focus in and out events
- Added an initial implementation of the GameInput API
- Improved the behavior of event.target
- Improved add/remove event listener behavior when dispatching
- Improved bounds check for bezier curves
- Improved the behavior of mouse event buttonDown
- Initial re-implementation of URLLoader for native
- Added handling for Lime application.frameRate
- Fixed SystemPath (legacy)


3.0.6 (05/14/2015)
------------------

- Fix regression in event dispatch behavior


3.0.5 (05/13/2015)
------------------

- Improved formatting for thrown errors on HTML5
- Separated the behavior of event preventDefault from stopPropagation
- Fixed the event dispatch order for DisplayObjectContainer
- Fixed support for -Dhybrid using latest Lime release


3.0.4 (05/12/2015)
------------------

- Improved accuracy of HTML5 canvas Graphics renderer
- Added support for window hardware=false
- Added initial Cairo renderer support
- Made big improvements to HTML5 canvas TextField input
- Added MouseEvent.MOUSE_LEAVE event support
- Improved HTML5 canvas linear gradient support
- Improved Stage3D texture uploads
- Implemented BitmapData.getColorBoundsRect
- Improved checks for invalid BitmapData in Assets
- Improved beginBitmapFill for GL Graphics
- Improved pixel snapping support for GL rendering
- Improved cleanup of native sound channels
- Improved compatibility between Stage3D and internal GL rendering
- Fixed HTML5 canvas scrollRect
- Fixed handling of embedded fonts in some cases
- Fixed some issues with bounds calculations
- Fixed support for initial SoundTransform volume on native
- Improved non-blocking HTTPS support (legacy)


3.0.3 (04/21/2015)
------------------

- Improved hit test when there are interactive and non-interactive matches
- Improved accuracy of text metrics
- Improved accuracy of GL TextField glyph positioning
- Added wordWrap support to canvas TextField
- Added handling of stage.focus on mouse down
- Fixed the start time and loop count for native sounds
- Fixed the behavior of sprite.contains to loop recursively
- Fixed upside-down BitmapData in some cases when using GL bitmapData.draw
- Fixed layering of GL bitmapData.draw over existing BitmapData contents
- Improved performance of getRGBAPixels (legacy)


3.0.2 (04/15/2015)
------------------

- Improved handling of keyCode/charCode in keyboard events
- Improved the frame timing when using hybrid mode
- Improved the font lookup behavior of GL TextField
- Added better auto-size left support to GL TextField
- Added basic text line metrics in TextField
- Added support for compilation with -Ddisable-cffi
- Added dynamic DisplayObject field support for MovieClip
- Fixed UVs when using drawTiles with bitmapData.draw (GL)
- Fixed blendMode setting when using bitmapData.draw (GL)


3.0.1 (04/09/2015)
------------------

- Improved -Dhybrid support
- Improved handling of key codes in events
- Fixed alpha and blendMode for bitmapData.draw in GL


3.0.0 (04/08/2015)
------------------

- Added -Dhybrid support (Lime 2 + OpenFL legacy)
- Added initial support for gradient fills in canvas
- Added -Ddisable-legacy-audio for use with hybrid builds
- Added -Ddisable-legacy-networking for use with hybrid builds
- Improved the behavior of graphics.drawRoundRect in GL
- Updated OpenFL legacy for use with Lime 2.3.1
- Improved the transparency of bitmapData.draw renders in GL
- Fixed the count for HTML5 sound looping
- Fixed the solid and bitmap fill positioning in GL
- Fixed displayObject.getBounds for objects with graphics
- Fixed the default font paths used for Linux systems
- Fixed displayObject.hitTestPoint to use stage (not local) coordinates
- Added support for stage.softKeyboardRect in iOS (legacy)


3.0.0-beta.3 (03/26/2015)
-------------------------

- Updated for Lime 2.3
- Improved handling of default framebuffer on iOS
- Fixed mapping of the meta/command key
- Fixed System.exit


3.0.0-beta.2 (03/25/2015)
-------------------------

- Added support for default fonts in GL TextField
- Fixed an issue when unserializing SharedObjects
- Fixed an issue when embedding images
- Fixed builds when using "-Dlegacy" with the HTML5 target
- Fixed the GL window background color


3.0.0-beta (03/20/2015)
-----------------------

_Legacy OpenFL v2 behavior is available using -Dv2 or -Dlegacy_

- Added support for Haxe 3.2
- Added support for using OpenFL as a Lime module
- Added initial support for GL colorTransform
- Added initial support for GL masks
- Added initial support for OpenGL BitmapData.draw
- Added initial OpenGL TextField support
- Added fullscreen toggle support
- Implemented key modifiers for mouse events
- Implemented support for mouse wheel events
- Implemented Sound.fromFile
- Made drawTiles respect the parent (x, y) position
- Made drawTiles respect the parent alpha value
- Made Stage inherit from DisplayObjectContainer, not Sprite
- Fixed the implied (0, 0) start position in Graphics
- Fixed line thickness evaluation in Graphics
- Fixed an issue with SoundChannel peak in Neko
- Improved support for node.js


2.2.8 (03/02/2015)
------------------

#### Flash

- Fixed Tilesheet TILE_ROTATION

#### HTML5, Native (next)

- Added modifier support to keyboard events
- Added initial MOUSE_OVER/MOUSE_OUT support
- Added initial SimpleButton support
- Added initial input TextField support on HTML5

#### Native (v2)

- Added stage.softKeyboardRect for Android
- Added support for Mac fullscreen keyboard shortcut
- Fixed GLShader isValid/isInvalid
- Fixed dead-code elimination with TextFormat class
- Fixed GL.getParameter


2.2.7 (02/20/2015)
------------------

#### General

- Added TILE_BLEND_SUBTRACT to drawTiles
- Fixed issue calling "openfl" from a batch file

#### HTML5, Native (next)

- Updated the style of the default preloader
- Improved handling of HTML5 loaderInfo.url
- Improved calculation of HTML5 TextField height
- Restored support for displayObject.mask in HTML5
- Fixed difficulty changing stage align/scaleMode


2.2.6 (02/13/2015)
------------------

#### General

- Fixed regression in HTML5 font asset embedding
- Minor Stage3D improvements

#### HTML5, Native (next)

- Added support for Emscripten
- Improved handling of conflicting main class names


2.2.5 (02/11/2015)
------------------

#### General

- Improved documentation
- Implemented Capabilities.version
- Switched to Lime 2.1 System.getTimer where appropriate
- Improved Stage3D render-to-texture support
- Switched #if lime_legacy to #if !openfl_next, internally

#### HTML5, Native (next)

- Fixed conflicts with projects that use an "app" package
- Added initial alpha support for transform.colorTransform

#### Native (v2)

- Fixed support for the BlackBerry 10.3 simulator
- Fixed SAMPLE_DATA sounds on Android
- Fixed bindFramebuffer (null) behavior on iOS
- Improved the behavior of GL.getParameter


2.2.4 (01/22/2015)
------------------

#### General

- Added bitmapData.encode
- Added transform.matrix3D (using 2D matrix values for now)
- Added openfl.system.TouchscreenType
- Updated Sound.js, added error event dispatching for it
- Improved compatibility for the Stage3D layer

#### HTML5, Native (next)

- Combined js-flatten, DCE full and -minify for "html5 -final"
- Added graphics.drawPath
- Added graphics.lineStyle with alpha support to canvas
- Added support for Tilesheet.TILE_BLEND_ADD in canvas
- Improved bitmapData.getVector performance
- Fixed the event.target in Event.ADDED events

#### Native (v2)

- Reverted the Int32 change in bitmapData.getPixel32
- Improved Lib.getTimer on Neko
- Fixed sprite.getBounds (null)


2.2.3 (01/13/2015)
------------------

#### General

- Merged in the Away3D compatibility layer for Stage3D
- Added support for creating new empty SoundChannel instances
- Added support for bitmapData.merge()
- Improved compatibility with Haxe dead-code elimination

#### HTML5, Native (next)

- Improved the correctness of getPixels/setPixels
- Improved text align for HTML5 canvas TextField
- Fixed a minor issue in the Flash/HTML5 preloader

#### Native (v2)

- Added Event.COMPLETE/IOErrorEvent.IO_ERROR events to Sound
- Fixed large bitmapData.getPixel32() values on Neko
- Fixed the color order for getRGBAPixels
- Improved the load order for native fonts


2.2.2 (01/02/2015)
------------------

#### HTML5, Native (next)

- Improved the behavior of getObjectsUnderPoint
- Fixed an error in Graphics.lineStyle on Neko


2.2.1 (01/01/2015)
------------------

#### HTML5, Native (next)

- Now the document class is added to stage before new ()
- Improved the hitTest logic for both Sprite and Shape
- Fixed inline text styles in HTML5 TextField
- Expanded Capabilities to better match the Flash API
- Fixed Matrix.createBox

#### Native (v2)

- Expanded Capabilities to better match the Flash API
- Fixed Matrix.createBox


2.2.0 (12/31/2014)
------------------

#### HTML5, Native (next)

- Added MouseEvent.DOUBLE_CLICK event
- Added Mouse hide/show support
- Added support for buttonMode/useHandCursor
- Added Point.copyFrom
- Improved the behavior of getRect and related functions
- Improved the behavior of getObjectsUnderPoint
- Improved Graphics.lineStyle color
- Fixed font.fontName for embedded HTML5 fonts
- Fixed event.target when clicking a Bitmap
- Fixed BitmapData getPixels/paletteMap
- Fixed removeEventListener on Neko
- Updated the behavior of SampleDataEvent
- Updated to match Flash 12 addEventListener behavior

#### Native (v2)

- Improved the behavior of MouseEvent.DOUBLE_CLICK
- Migrated to the "next" EventDispatcher to fix issues
- Fixed support for Windows icons
- Fixed BitmapData paletteMap
- Moved "pixelSnapping" from DisplayObject to Bitmap
- Updated BitmapData.getRGBAPixels
- Fixed removeEventListener on Neko
- Updated to match Flash 12 addEventListener behavior
- Minor fix for development Haxe releases


2.1.8 (12/21/2014)
------------------

#### HTML5

- Fixed positioning for DOM shape rendering
- Fixed the "dirty" flag on HTML5 TextField

#### Java

- Implemented improvements for beta Java support


2.1.7 (12/04/2014)
------------------

#### HTML5, Native (next)

- Improved Graphics.drawRoundRect
- Improved OpenGL Tilesheet.drawTiles
- Restored middle/right mouse button events
- Fixed HTML5 support of openfl.media.Video

#### Native (v2)

- Fixes for DisplayObject.hitTestObject
- Fixed compilation when openfl.media.Video is imported
- Added non-op Graphics.cubicCurveTo for compatibility


2.1.6 (11/20/2014)
------------------

#### General

- Fixed API documentation script

#### Flash

- Improved the openfl.Assets cache

#### HTML5, Native (next)

- Added OpenGL Tilesheet.drawTiles
- Improved OpenGL Graphics.drawTriangles
- Made other improvements OpenGL Graphics class
- Improved Graphics.drawRect on canvas
- Fixed a divide-by-zero issue in Matrix3D.decompose
- Improved openfl.Vector array access in Neko
- Improved openfl.display.SimpleButton
- Improved the openfl.Assets cache

#### Native (v2)

- Added OpenGLView.dispose() (similar to "next")
- Improved cleanup in openfl.display.LoaderInfo
- Fixed typed array use in GL uniformMatrix
- Removed v2 openfl.Vector, preferring the "next" implementation


2.1.5 (11/01/2014)
------------------

#### HTML5, Native (next)

- Matrix fix in OpenGL display list rendering
- Improved OpenGL Graphics rendering
- Improved font handling to use true font names
- Embedded fonts are now automatically registered

#### Native (v2)

- Improved font handling to use true font names
- Embedded fonts are now automatically registered


2.1.4 (10/28/2014)
------------------

#### HTML5, Native (next)

- Fixed masking in canvas renderer

#### Native (v2)

- Fixed Assets.getText when asset is type BINARY


2.1.3 (10/23/2014)
------------------

#### General

- Added support for the "openfl" command again
- Fixed install of Lime using "openfl setup"

#### HTML5, Native (next)

- Improvements to OpenGL Graphics.drawTriangles


2.1.2 (10/20/2014)
------------------

#### General

- Added support for `<library path="" preload="" />`
- Added support for Tilesheet TILE_RECT
- Improved code completion in FlashDevelop

#### Flash

- Fixed mapping of openfl.geom.Matrix3D to flash.geom.Matrix3D
- Fixed mapping of openfl.geom.Orientation3D to flash.geom.Orientation3D
- Made Matrix3D use openfl.Vector instead of flash.Vector for consistency


2.1.1 (10/16/2014)
------------------

#### HTML5, Native (next)

- Fixed openfl.display.OpenGLView

#### Native (v2)

- Fix compilation of openfl.utils.JNI when not targeting Android


2.1.0 (10/14/2014)
------------------

#### General

- Migrated Flash and native (-Dnext) to Lime 2.0
- Unified each target backend under a single openfl.* class set
- Preserved the older native backend under openfl._v2, used by default

#### Flash

- Added Graphics.drawTiles
- Improved Tilesheet.drawTiles
- Fixed ArrayBufferView

#### HTML5, Native (next)

- Added openfl.geom.Orientation3D
- Improved openfl.geom.Matrix3D
- Fixed loading of images with GET parameters
- Improved embedded asset behavior
- Added OpenGL premultiplied alpha
- Added DisplayObject.hitTestPoint
- Added Graphics.drawRoundRect
- Improved OpenGL display list support
- Added initial OpenGL Graphics API support
- Added OpenGL BitmapData support
- Added Graphics.copyFrom
- Using -Djs-flatten on HTML5

#### Native (v2)

- Initial version (using Lime legacy)


2.0.1 (06/24/2014)
------------------

#### Native

- Added joystick input filtering to prevent redundant events
- Improved compatibility of openfl.net.SharedObject
- Added a userAgent property for openfl.net.URLRequest

#### HTML5

- Migrated to the new Lime 2.0, removed unnecessary code
- Added openfl.events.UncaughtErrorEvent
- Added BitmapData paletteMap, threshold and histogram
- Added BitmapData getVector/setVector
- Added Sprite startDrag/stopDrag
- Added openfl.net.Socket using web sockets
- Added a "count" parameter to Tilesheet.drawTiles
- Improved BitmapData.copyPixels
- Improved Graphics bitmap fill
- Fixed TextField multiline support in canvas
- Fixed webfont handling (Chrome)
- Fixed CSS transforms (Chrome)
- Fixed fullscreen stageWidth/stageHeight in DOM mode
- Minor fixes for ExternalInterface
- Added an initial WebGL renderer
- Improved openfl.Vector for older Haxe releases

#### Flash

- Added a non-op userAgent property for compatibility


2.0.0 (05/29/2014)
------------------

#### General

- Implemented support for live asset reloading (desktop)
- Many consistency improvements between target backends
- Combined "openfl-native" and "openfl-html5" into one "openfl" library
- Move from "flash" to "openfl" for all classes
- Improved the behavior of FocusEvent
- Added a new fast Vector implementation
- Added Assets.list

#### Native

- Fixed issues in the Android JNI class
- Added Event.isDefaultPrevented
- Improved the behavior of Event.CHANGE on native
- Fixed focus event behavior

#### HTML5

- Fixed ByteArray embedding in HTML5
- Exposed "openfl.embed" to allow control of HTML5 embeds from JavaScript
- Fixed coordinates reported from HTML5 touch events
- Added support for OpenGLView when targeting HTML5 -Ddom
- Added support for HTML5 "dependencies" to link additional scripts

#### Flash

- Fixed an issue with Stage focus when leaving the Flash preloader


1.4.2 (04/30/2014)
------------------

#### HTML5

- Improved the behavior of "textWidth" and "textHeight" for flash.text.TextField
- Fix for "over bubbling" of certain events
- Implemented "scrollRect" support for DOM (-Ddom) projects
- Fixed cases where world transforms could be invalid when calculating positions and sizes
- Increased caching to change styles less often when using DOM rendering
- Fixed z-ordering for DOM rendered projects
- Optimized flash.display.Graphics to not render when a fill is fully transparent
- Improved HTML text when using DOM renderering
- No longer keep events queue, allow events to dispatch immediately


1.4.1 (04/25/2014)
------------------

#### HTML5

- Improvements to DOM render caching behavior
- Fixed "border" and "background" properties for flash.text.TextField
- Fixed cases where flash.display.Graphics was considered invisible and not rendered
- Improved the behavior of "scrollRect" for flash.display.DisplayObject
- Fixes for alpha fades on flash.display.Sprite or flash.display.Shape "graphics"
- Added openfl.display.DOMSprite
- Implemented support for flash.media.Video
- Implemented better measurement for flash.text.TextField
- Added Event.ADDED and Event.REMOVED events
- Added a much smarter system for managing dirty transforms
- Fixes for flash.display.Graphics lines
- Fix when embedding assets of type "music"
- Implemented flash.ui.Mouse "show" and "hide"
- Fixed a small error in flash.display.BitmapData "copyPixels"


1.4.0 (04/22/2014)
------------------

#### General

- Updated to new OpenFL logo and icon
- Install hxcpp instead of hxlibc during setup

#### Native

- Now openfl.gl.GL accepts both Array<Float> and Float32Array values, where appropriate
- Implemented "cullFace" in openfl.gl.GL, as well as other minor fixes
- Fixed lime_bitmap_data_set_flags to use the right number of parameters
- Fixed a position offset error in openfl.utils.UInt8Array
- Implemented "followRedirects" in flash.net.URLLoader, still true by default
- Implemented "responseHeaders" in flash.net.HTTPStatusEvent
- Set hxcpp critical errors to throw in Haxe instead of stderr in debug builds

#### HTML5

- Fix (possible) infinite loop in flash.display.BitmapData.floodFill
- Fix bounds calculation for display objects
- Added Event.ACTIVATE and Event.DEACTIVATE when leaving/entering window
- Added "copyFrom" and "setTo" for flash.geom.Matrix
- Added "copyFrom" to flash.geom.Rectangle and fixed internal "expand" method
- Copied additional classes from "openfl-html5-dom"
- Changed flash.display.DisplayObject to allow override of more core properties
- Skipped creation of a canvas for flash.display.Graphics with a size of zero
- Improved the "transform.matrix" property for flash.display.DisplayObject
- Created a DOM render path (use -Ddom while compiling or <haxedef name="dom" />)
- Silenced keyLocation warnings on certain browsers
- Toggling canvas smoothing based upon "smoothing" value of flash.display.Bitmap
- Added "unload" to flash.net.Loader and "invalidate" to flash.display.Stage
- Fixed issue when using "drawTiles" with tiles with a width or height <= 0
- Fixed "rect" for flash.display.BitmapData
- Switched from Howler.js to SoundJS for audio backend
- Implemented support for automatically embedding of webfonts
- Disabled "image drag" behavior in Firefox
- Added support for older Haxe releases, tested on Haxe 3.1, possibly compatible with 3.0
- Added Event.ADDED_TO_STAGE event for the document class
- Populating the "content" property of flash.display.Loader
- Added flash.events.FocusEvent support
- Consistency fixes to the event capture/target/bubble implementation
- Fixed bubbling for manually dispatched events
- Made KeyboardEvents dispatch through the currently focused object
- Added initial "scrollRect" support for flash.display.DisplayObject
- Fixed bounds checking for objects that have an alpha of 0 but are visible
- Added initial support for bitmap fill matrix in flash.display.Graphics


1.3.0 (03/18/2014)
------------------

#### General

- Improved the Assets.embedBitmap macro
- Fixed Assets.getBitmapData when the BitmapData was disposed
- Added Firefox OS support

#### Native

- Fixed touch event duplication
- Minor fixes for flash.net.SharedObject
- Added initial stereoscopic 3D support

#### HTML5

- Added a brand-new HTML5 target, too many improvements to list!

#### Flash

- Improved default Flash preloader


1.2.3 (03/04/2014)
------------------

#### General

- Add references for JoystickEvent.DEVICE_ADDED and JoystickEvent.DEVICE_REMOVED
- Add "currentFPS" to openfl.display.FPS
- Add "count" parameter for openfl.display.Tilesheet drawTiles
- Do not add --no-inline to Flash debug builds (this can be added on the command-line)
- Remove custom UInt type, since Haxe 3.1 supports UInt
- Restore Flash UInt types, since Haxe now converts between Int and UInt naturally
- Updated for automated builds: http://openfl.org/builds/openfl

#### Native

- Fix behavior of "removeChildren" in flash.display.DisplayObjectContainer
- flash.filters.GlowFilter no longer extends flash.filters.DropShadowFilter
- Dispatch MouseEvent.MOUSE_OVER/MOUSE_OUT/ROLL_OVER/ROLL_OUT events when using touch as well
- Added support for JoystickEvent.DEVICE_ADDED and JoystickEvent.DEVICE_REMOVED
- Added "setTo" to flash.geom.Rectangle
- Improved working directory behavior in Linux
- Updates to flash.net.XMLSocket
- Improvements to threaded audio behavior
- Added support for Android "immersive mode"
- Fixes to Android joystick handling, supporting newer OUYA gamepad hardware
- Updates to improve support for pre-multiplied alpha
- Improvements to "paletteMap" in flash.display.BitmapData
- Improved Android timing scheme to prevent over-eager render or update calls
- Added "count" parameter to openfl.display.Tileshet drawTiles
- Moved template files to Lime
- Fixed support for "perlinNoise" in flash.display.BitmapData
- Added flash.display.FrameLabel
- Fixes to flash.net.URLLoader


1.2.2 (12/31/2013)
------------------

#### General

- Fixed case where Assets.getMusic could return disposed sound

#### Native

- Minor fix for haxe.Timer
- Minor fix in Android showKeyboard
- Prevented infinite loop in EventDispatcher

#### HTML5

- Improved handling of flash.media.Video
- Minor compile fixes


1.2.1 (12/18/2013)
------------------

#### General

- Merged the "create project" template into OpenFL
- Cleaned up the run scripts to rely upon Lime
- Fix case where Assets.getSound could return disposed sound

#### Native

- Improved handling of haxe.Timer
- Updated for Tizen emulator support

#### HTML5

- Added Rectangle.setTo
- Added DisplayObjectContainer.removeChildren
- Fixed support for GIF images
- Minor compile fixes


1.2.0 (12/10/2013)
------------------

#### General

- Added a new Tizen target
- Added Assets.getMusic

#### Native

- Added support for threaded audio streaming
- Added BitmapData.paletteMap
- Added stage.color
- Fixed case where tiny text rendered improperly
- Fixed issues in openfl.utils.JNI
- Fix to Sound bytesLoaded/bytesTotal
- Fixes for flash.net.Socket
- Minor improvement to Android -debug handling
- Improved support for UncaughtErrorEvent

#### HTML5

- Added Stage.color
- Fixed Bitmap reference optimization
- Fixed ByteArray.writeBytes
- Improved ErrorEvent
- Minor compile fixes


1.1.4 (11/05/2013)
------------------

#### Native

- Improved support for OpenAL audio
- Minor fixes


1.1.3 (11/02/2013)
------------------

#### Native

- Fixed Stage.quality setting
- Add a cap to Android framerate to <= 60 FPS for better performance
- Add hook for GL readPixels
- Fix file boundaries when streaming sound on Android


1.1.2 (10/31/2013)
------------------

#### Native

- Made improvements to typed arrays
- Added DisplayObjectContainer.removeChildren
- Fixed _sans for OS X Mavericks and iOS 7
- Improved handling of unsupported filters


1.1.1 (10/27/2013)
=====

#### Native

- Updated OpenAL for Android
- Fixed OpenAL audio looping
- Added ARMv7 binaries for Android by default

#### HTML5

- Added Matrix3D.copyFrom
- Added GL.getExtension
- Fixed openfl.Assets embedded assets
- Minor fixes


1.1.0 (10/26/2013)
------------------

#### General

- Added a new "asset library" system
- Added Assets isLocal, exists, getPath
- Added Assets loadBitmapData, loadFont, loadSound
- Added Assets loadText, loadBytes
- Added Assets.cache.enabled
- Starting caching fonts and sounds in addition to BitmapData
- Added Tilesheet getTileCenter, getTileRect, getTileUVs
- Improved the "openfl rebuild" command
- Made it easier to override default OpenFL backends
- Added support for middle and right mouse events

#### Native

- Moved to SDL2 and OpenAL on Windows, Mac and Linux
- Moved to OpenAL on Android
- Created a new Android extension system
- Added 64-bit Neko support
- Added additional iOS icon sizes
- Added JNI.createInterface
- Fixed --no-traces on Android
- Fixed NMEFont, renamed to AbstractFont
- Fixed ByteArray.readUTFBytes on Neko
- Made the Android permissions dynamic
- Added a non-op SharedObject.close for compatibility
- Fixed support of dead-code elimination
- Fixes for SoundChannel
- Improved flash.net.Socket
- Fixed target/relatedObject for MOUSE_OVER events
- Added flash.events.UncaughtErrorEvents

#### HTML5

- Added Point.setTo
- Added "target" support in Lib.getURL
- Fixed `<assets path="" embed="true" />`
- Fixed getObjectUnderPoint when using scaled bitmaps
- Fixed SoundChannel Event.SOUND_COMPLETE

#### Flash

- Moved to a standard trace(), removed override


1.0.8 (08/30/2013)
------------------

#### Native

- Improved the behavior of Stage.frameRate for consistency
- Implemented many openfl.utils.JNI improvements
- Improved handling of the iOS status bar


1.0.7
-----

#### Native

- Added flash.net.Socket and flash.net.XMLSocket
- Improved relative path handling on Windows and Linux


1.0.6
-----

#### General

- Improved handling of SWF assets
- Improved API documentation
- Forwarding defines when using "openfl rebuild"
- Improved the FPS counter

#### Native

- Fixed support for Mac64 NDLL type


1.0.5 (07/23/2013)
------------------

#### General

- Added support for overriding target backends

#### Native

- Added Point.setTo
- Added Rectangle copyFrom, toString
- Added Matrix copyFrom, copyRowTo, copyRowFrom
- Added Matrix copyColumnTo, copyColumnFrom, setTo, toString
- Fixed a rare issue in the static initialization order
- Fixed displayObjectContainer.contains
- Improved bitmapData.dispose

#### HTML5

- Improved Lib.getURL
- Fixed loaderInfo.parameters
- Added flash.external.ExternalInterface
- Improved handling of touch and mouse events


1.0.4
-----

#### General

- Fixed handling of UInt type

#### Native

- Added improvements to gamepad support
- Fixed keyboard for Android 2.3

#### HTML5

- Improve mouse and touch event coordinates
- Fix DisplayObjectContainer .visible handling
- Improvements to DisplayObjectContainer behavior
- Improved Graphics.drawRoundRect
- Improved focus and keyboard event handling
- Minor Graphics path fix
- Other minor fixes


1.0.3
-----

#### General

- Improved the "openfl setup" command

#### Native

- Added improvements for OUYA

#### HTML5

- Update x/y values when setting transform matrices
- Fixed recovery from a width and height of zero


1.0.2
-----

#### General

- Fixed handling of inline macros

#### Native

- Fixed default ALT+ENTER behavior on Windows and Linux
- Added joystick support for Android

#### HTML5

- Added ByteArray.toString


1.0.1 (06/19/2013)
------------------

#### General

- Minor code completion fixes

#### HTML5

- Improved handling of applicationDomain


1.0.0 (06/15/2013)
------------------

- Initial release: http://www.openfl.org/blog/2013/07/10/introducing-openfl/

