package openfl.media;

#if !flash
import haxe.Int64;
import openfl.errors.ArgumentError;
import openfl.errors.EOFError;
import openfl.errors.IOError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.net.URLRequest;
import openfl.utils.ByteArray;
import openfl.utils.Future;
#if (js && html5)
import lime.media.AudioManager;
import lime.media.WebAudioContext;
#end
#if lime_openal
import lime.media.AudioManager;
import lime.media.OpenALAudioContext;
#end
#if (lime >= "8.4.0")
import haxe.io.Bytes;
#end
#if lime_howlerjs
import lime.media.howlerjs.Howler;
#end
#if lime
import openfl.utils._internal.UInt8Array;
import lime.media.AudioBuffer;
import lime.media.AudioSource;
#end

/**
	The Sound class lets you work with sound in an application. The Sound class
	lets you create a Sound object, load and play an external MP3 file into
	that object, close the sound stream, and access data about the sound, such
	as information about the number of bytes in the stream and ID3 metadata.
	More detailed control of the sound is performed through the sound source
	 -  the SoundChannel or Microphone object for the sound — and through the
	properties in the SoundTransform class that control the output of the sound
	to the computer's speakers.

	In Flash Player 10 and later and AIR 1.5 and later, you can also use
	this class to work with sound that is generated dynamically. In this case,
	the Sound object uses the function you assign to a `sampleData`
	event handler to poll for sound data. The sound is played as it is
	retrieved from a ByteArray object that you populate with sound data. You
	can use `Sound.extract()` to extract sound data from a Sound
	object, after which you can manipulate it before writing it back to the
	stream for playback.

	To control sounds that are embedded in a SWF file, use the properties in
	the SoundMixer class.

	**Note**: The OpenFL Sound API differs from ActionScript
	2.0. In OpenFL, you cannot take sound objects and arrange them in
	a hierarchy to control their properties.

	When you use this class, consider the following security model:


	* Loading and playing a sound is not allowed if the calling file is in
	a network sandbox and the sound file to be loaded is local.
	* By default, loading and playing a sound is not allowed if the calling
	file is local and tries to load and play a remote sound. A user must grant
	explicit permission to allow this type of access.
	* Certain operations dealing with sound are restricted. The data in a
	loaded sound cannot be accessed by a file in a different domain unless you
	implement a cross-domain policy file. Sound-related APIs that fall under
	this restriction are `Sound.id3`,
	`SoundMixer.computeSpectrum()`,
	`SoundMixer.bufferTime`, and the `SoundTransform`
	class.


	However, in Adobe AIR, content in the `application` security
	sandbox (content installed with the AIR application) are not restricted by
	these security limitations.

	For more information related to security, see the Flash Player Developer
	Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).

	@event complete   Dispatched when data has loaded successfully.
	@event id3        Dispatched by a Sound object when ID3 data is available
					  for an MP3 sound.
	@event ioError    Dispatched when an input/output error occurs that causes
					  a load operation to fail.
	@event open       Dispatched when a load operation starts.
	@event progress   Dispatched when data is received as a load operation
					  progresses.
	@event sampleData Dispatched when the runtime requests new audio data.

	@see [Working with sound](https://books.openfl.org/openfl-developers-guide/working-with-sound/)
	@see [Playing sounds](https://books.openfl.org/openfl-developers-guide/working-with-sound/playing-sounds.html)
	@see [Loading external sound files](https://books.openfl.org/openfl-developers-guide/working-with-sound/loading-external-sound-files.html)
	@see [Working with sound assets](https://books.openfl.org/openfl-developers-guide/working-with-sound/working-with-sound-assets.html)
	@see [Controlling sound volume and panning](https://books.openfl.org/openfl-developers-guide/working-with-sound/controlling-sound-volume-and-panning.html)
	@see [Working with dynamically generated audio](https://books.openfl.org/openfl-developers-guide/working-with-sound/working-with-dynamically-generated-audio.html)
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime.media.AudioBuffer)
@:access(lime.utils.AssetLibrary)
@:access(openfl.events.Event)
@:access(openfl.media.SoundMixer)
@:access(openfl.media.SoundChannel)
@:access(openfl.net.URLRequest)
@:autoBuild(openfl.utils._internal.AssetsMacro.embedSound())
class Sound extends EventDispatcher
{
	/**
		Returns the currently available number of bytes in this sound object. This
		property is usually useful only for externally loaded files.
	**/
	public var bytesLoaded(default, null):Int;

	/**
		Returns the total number of bytes in this sound object.
	**/
	public var bytesTotal(default, null):Int;

	/**
		Provides access to the metadata that is part of an MP3 file.
		MP3 sound files can contain ID3 tags, which provide metadata about the
		file. If an MP3 sound that you load using the `Sound.load()` method
		contains ID3 tags, you can query these properties. Only ID3 tags that
		use the UTF-8 character set are supported.

		Flash Player 9 and later and AIR support ID3 2.0 tags, specifically
		2.3 and 2.4. The following tables list the standard ID3 2.0 tags and
		the type of content the tags represent. The `Sound.id3` property
		provides access to these tags through the format `my_sound.id3.COMM`,
		`my_sound.id3.TIME`, and so on. The first table describes tags that
		can be accessed either through the ID3 2.0 property name or the
		Haxe property name. The second table describes ID3 tags that
		are supported but do not have predefined properties in Haxe.

		| ID3 2.0 tag | Corresponding Sound class property |
		| --- | --- |
		| COMM | Sound.id3.comment |
		| TALB | Sound.id3.album |
		| TCON | Sound.id3.genre |
		| TIT2 | Sound.id3.songName |
		| TPE1 | Sound.id3.artist |
		| TRCK | Sound.id3.track |
		| TYER | Sound.id3.year |

		The following table describes ID3 tags that are supported but do not
		have predefined properties in the Sound class. You access them by
		calling `mySound.id3.TFLT`, `mySound.id3.TIME`, and so on. **NOTE:**
		None of these tags are supported in Flash Lite 4.

		| Property | Description |
		| --- | --- |
		| TFLT | File type |
		| TIME | Time |
		| TIT1 | Content group description |
		| TIT2 | Title/song name/content description |
		| TIT3 | Subtitle/description refinement |
		| TKEY | Initial key |
		| TLAN | Languages |
		| TLEN | Length |
		| TMED | Media type |
		| TOAL | Original album/movie/show title |
		| TOFN | Original filename |
		| TOLY | Original lyricists/text writers |
		| TOPE | Original artists/performers |
		| TORY | Original release year |
		| TOWN | File owner/licensee |
		| TPE1 | Lead performers/soloists |
		| TPE2 | Band/orchestra/accompaniment |
		| TPE3 | Conductor/performer refinement |
		| TPE4 | Interpreted, remixed, or otherwise modified by |
		| TPOS | Part of a set |
		| TPUB | Publisher |
		| TRCK | Track number/position in set |
		| TRDA | Recording dates |
		| TRSN | Internet radio station name |
		| TRSO | Internet radio station owner |
		| TSIZ | Size |
		| TSRC | ISRC (international standard recording code) |
		| TSSE | Software/hardware and settings used for encoding |
		| TYER | Year |
		| WXXX | URL link frame |

		When using this property, consider the Flash Player security model:

		* The `id3` property of a Sound object is always permitted for SWF
		files that are in the same security sandbox as the sound file. For
		files in other sandboxes, there are security checks.
		* When you load the sound, using the `load()` method of the Sound
		class, you can specify a `context` parameter, which is a
		SoundLoaderContext object. If you set the `checkPolicyFile` property
		of the SoundLoaderContext object to `true`, Flash Player checks for a
		URL policy file on the server from which the sound is loaded. If a
		policy file exists and permits access from the domain of the loading
		SWF file, then the file is allowed to access the `id3` property of the
		Sound object; otherwise it is not.

		However, in Adobe AIR, content in the `application` security sandbox
		(content installed with the AIR application) are not restricted by
		these security limitations.

		For more information related to security, see the Flash Player
		Developer Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).
	**/
	public var id3(get, never):ID3Info;

	/**
		Returns the buffering state of external MP3 files. If the value is
		`true`, any playback is currently suspended while the object
		waits for more data.
	**/
	public var isBuffering(default, null):Bool;

	/**
		Indicates whether the `url` property has been truncated, because the
		sound is in a security sandbox that this code has no access to. OpenFL
		truncates no URL, so this is always `false`.
	**/
	public var isURLInaccessible(default, null):Bool;

	/**
		The length of the current sound in milliseconds.
	**/
	public var length(get, never):Float;

	/**
		The URL from which this sound was loaded. This property is applicable only
		to Sound objects that were loaded using the `Sound.load()`
		method. For Sound objects that are associated with a sound asset from a
		SWF file's library, the value of the `url` property is
		`null`.

		When you first call `Sound.load()`, the `url`
		property initially has a value of `null`, because the final URL
		is not yet known. The `url` property will have a non-null value
		as soon as an `open` event is dispatched from the Sound
		object.

		The `url` property contains the final, absolute URL from
		which a sound was loaded. The value of `url` is usually the
		same as the value passed to the `stream` parameter of
		`Sound.load()`. However, if you passed a relative URL to
		`Sound.load()` the value of the `url` property
		represents the absolute URL. Additionally, if the original URL request is
		redirected by an HTTP server, the value of the `url` property
		reflects the final URL from which the sound file was actually downloaded.
		This reporting of an absolute, final URL is equivalent to the behavior of
		`LoaderInfo.url`.

		In some cases, the value of the `url` property is truncated;
		see the `isURLInaccessible` property for details.
	**/
	public var url(default, null):String;

	@:noCompletion private static inline var EXTRACT_RATE:Int = 44100;
	@:noCompletion private static inline var EXTRACT_BLOCK:Int = 4096;

	@:noCompletion private var __extractPosition:Int = 0;
	@:noCompletion private var __isPCM:Bool = false;
	@:noCompletion private var __closedLoads:Int = 0;
	@:noCompletion private var __urlLoading:Bool = false;

	#if lime
	// Those that wait for the end of the load
	@:noCompletion private var __pendingSoundChannels:Array<SoundChannel> = [];
	@:noCompletion private var __buffer:AudioBuffer;
	#end

	#if (js && html5)
	@:noCompletion private var __decodedBuffer:js.html.audio.AudioBuffer;
	@:noCompletion private var __decodedFrom:Dynamic;

	public var sampleRate(get, never):Int;

	private var __webAudioContext:WebAudioContext = null;
	#end

	#if lime_openal
	public var sampleRate(get, never):Int;

	private var __alAudioContext:OpenALAudioContext = null;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(Sound.prototype, {
			"id3": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_id3 (); }")},
			"length": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_length (); }")},
		});
	}
	#end

	/**
		Creates a new Sound object. If you pass a valid URLRequest object to the
		Sound constructor, the constructor automatically calls the
		`load()` function for the Sound object. If you do not pass a
		valid URLRequest object to the Sound constructor, you must call the
		`load()` function for the Sound object yourself, or the stream
		will not load.

		Once `load()` is called on a Sound object, you can't later
		load a different sound file into that Sound object. To load a different
		sound file, create a new Sound object.
		In Flash Player 10 and later and AIR 1.5 and later, instead of using
		`load()`, you can use the `sampleData` event handler
		to load sound dynamically into the Sound object.

		@param stream  The URL that points to an external MP3 file.
		@param context An optional SoundLoader context object, which can define
					   the buffer time (the minimum number of milliseconds of MP3
					   data to hold in the Sound object's buffer) and can specify
					   whether the application should check for a cross-domain
					   policy file prior to loading the sound.
	**/
	public function new(stream:URLRequest = null, context:SoundLoaderContext = null)
	{
		super(this);

		bytesLoaded = 0;
		bytesTotal = 0;
		isBuffering = false;
		isURLInaccessible = false;
		url = null;

		if (stream != null)
		{
			load(stream, context);
		}
		#if (js && html5)
		if (stream == null && AudioManager.context != null)
		{
			switch (AudioManager.context.type)
			{
				case WEB:
					__webAudioContext = AudioManager.context.web;
				default:
			}
		}
		#end
		#if lime_openal
		if (stream == null && AudioManager.context != null)
		{
			switch (AudioManager.context.type)
			{
				case OPENAL:
					__alAudioContext = AudioManager.context.openal;
				default:
			}
		}
		#end
	}

	/**
		Closes the stream, causing any download of data to cease. No data may
		be read from the stream after the `close()` method is called.

		@throws IOError The stream could not be closed, or the stream was not
						open.
	**/
	public function close():Void
	{
		#if lime
		// What still arrives of the file is not for this sound anymore. The listeners who hear of the end of a load can call
		// this too, when channels still wait.
		__closedLoads++;
		__urlLoading = false;
		__stopPendingSoundChannels();

		if (__buffer != null)
		{
			SoundMixer.__unregisterSoundChannelByBuffer(__buffer);
			__buffer.dispose();
			__buffer = null;
		}
		#end
	}

	/**
		Extracts raw sound data from a Sound object.

		This method is designed to be used when you are working with
		dynamically generated audio, using a function you assign to the
		`sampleData` event for a different Sound object. That is, you can use
		this method to extract sound data from a Sound object. Then you can
		write the data to the byte array that another Sound object is using to
		stream dynamic audio.

		The audio data is placed in the target byte array starting from the
		current position of the byte array. The audio data is always exposed
		as 44100 Hz Stereo. The sample type is a 32-bit floating-point value,
		which can be converted to a Number using `ByteArray.readFloat()`.

		A sound file at 22050 Hz, 11025 Hz or another whole fraction of 44100
		Hz gives each of its samples two times, four times and so on. Sound at
		any other rate, and sound from `loadPCMFromByteArray()`, is converted.

		On HTML5, only sounds the browser has decoded whole can be read, not
		those that play through an audio element. Reading a sound needs Lime
		8.4 or newer.

		@param target A ByteArray object in which the extracted sound samples
					  are placed.
		@param length The number of sound samples to extract. A sample
					  contains both the left and right channels, that is, two
					  32-bit floating-point values.
		@param startPosition The sample at which extraction begins, counted at
					  the rate of the sound file. If you don't specify a value,
					  the first call to `Sound.extract()` starts at the
					  beginning of the sound, and later calls without a value
					  carry on through the file.
		@return The number of samples written to the ByteArray specified in
				the `target` parameter, or, once the end of a sound file cut
				the call short, the number read from the file.
	**/
	public function extract(target:ByteArray, length:Float, startPosition:Float = -1):Float
	{
		// Not a number as well, as in AIR
		if (target == null || !(length > 0)) return 0;

		var rate = __getFrameRate();
		if (rate <= 0) return 0;

		if (Math.isNaN(startPosition))
		{
			__extractPosition = 0;
		}
		else if (startPosition >= 0)
		{
			__extractPosition = __toFrameCount(startPosition);
		}

		var count = __toFrameCount(length);
		var repeats = Math.round(EXTRACT_RATE / rate);

		// 5512 Hz stands for the 5512.5 Hz that a SWF and an MP3 have
		if (rate == EXTRACT_RATE || (!__isPCM && Math.abs(rate * repeats - EXTRACT_RATE) <= 4))
		{
			return __extractRepeated(target, count, repeats);
		}
		return __extractConverted(target, count, rate);
	}

	#if lime
	/**
		Creates a new Sound from an AudioBuffer immediately.

		@param	buffer	An AudioBuffer instance
		@returns	A new Sound
	**/
	public static function fromAudioBuffer(buffer:AudioBuffer):Sound
	{
		var sound = new Sound();
		sound.__buffer = buffer;
		return sound;
	}
	#end

	/**
		Creates a new Sound from a file path synchronously. This means that the
		Sound will be returned immediately (if supported).

		HTML5 and Flash do not support creating Sound synchronously, so these targets
		always return `null`.

		In order to load files from a remote web address, use the `loadFromFile` method,
		which supports asynchronous loading.

		@param	path	A local file path containing a sound
		@returns	A new Sound if successful, or `null` if unsuccessful
	**/
	public static function fromFile(path:String):Sound
	{
		#if lime
		var buffer = AudioBuffer.fromFile(path);
		if (buffer == null)
		{
			throw new IOError("Error loading sound from file: " + path);
		}
		return fromAudioBuffer(buffer);
		#else
		return null;
		#end
	}

	/**
		Initiates loading of an external MP3 file from the specified URL. If you
		provide a valid URLRequest object to the Sound constructor, the
		constructor calls `Sound.load()` for you. You only need to call
		`Sound.load()` yourself if you don't pass a valid URLRequest
		object to the Sound constructor or you pass a `null` value.

		Once `load()` is called on a Sound object, you can't later
		load a different sound file into that Sound object. To load a different
		sound file, create a new Sound object.

		When using this method, consider the following security model:

		* Calling `Sound.load()` is not allowed if the calling file
		is in the local-with-file-system sandbox and the sound is in a network
		sandbox.
		* Access from the local-trusted or local-with-networking sandbox
		requires permission from a website through a URL policy file.
		* You cannot connect to commonly reserved ports. For a complete list
		of blocked ports, see "Restricting Networking APIs" in the _OpenFL
		Developer's Guide_.
		* You can prevent a SWF file from using this method by setting the
		`allowNetworking` parameter of the `object` and
		`embed` tags in the HTML page that contains the SWF
		content.

		 In Flash Player 10 and later, if you use a multipart Content-Type (for
		example "multipart/form-data") that contains an upload (indicated by a
		"filename" parameter in a "content-disposition" header within the POST
		body), the POST operation is subject to the security rules applied to
		uploads:

		* The POST operation must be performed in response to a user-initiated
		action, such as a mouse click or key press.
		* If the POST operation is cross-domain (the POST target is not on the
		same server as the SWF file that is sending the POST request), the target
		server must provide a URL policy file that permits cross-domain
		access.


		Also, for any multipart Content-Type, the syntax must be valid
		(according to the RFC2046 standards). If the syntax appears to be invalid,
		the POST operation is subject to the security rules applied to
		uploads.

		In Adobe AIR, content in the `application` security sandbox
		(content installed with the AIR application) are not restricted by these
		security limitations.

		For more information related to security, see the Flash Player
		Developer Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).

		@param stream  A URL that points to an external MP3 file.
		@param context An optional SoundLoader context object, which can define
					   the buffer time (the minimum number of milliseconds of MP3
					   data to hold in the Sound object's buffer) and can specify
					   whether the application should check for a cross-domain
					   policy file prior to loading the sound.
		@throws IOError       A network error caused the load to fail.
		@throws IOError       The `digest` property of the
							  `stream` object is not `null`.
							  You should only set the `digest` property
							  of a URLRequest object when calling the
							  `URLLoader.load()` method when loading a
							  SWZ file (an Adobe platform component).
		@throws SecurityError Local untrusted files may not communicate with the
							  Internet. You can work around this by reclassifying
							  this file as local-with-networking or trusted.
		@throws SecurityError You cannot connect to commonly reserved ports. For a
							  complete list of blocked ports, see "Restricting
							  Networking APIs" in the _OpenFL
							  Developer's Guide_.

		@see [Loading external sound files](https://books.openfl.org/openfl-developers-guide/working-with-sound/loading-external-sound-files.html)
	**/
	public function load(stream:URLRequest, context:SoundLoaderContext = null):Void
	{
		if (stream == null) return;

		stream.__checkDigest();
		url = stream.url;
		__urlLoading = true;
		var closedLoads = __closedLoads;

		#if lime
		#if openfl_pool_events
		var openEvent = Event.__pool.get();
		openEvent.type = Event.OPEN;
		#else
		var openEvent = new Event(Event.OPEN);
		#end

		dispatchEvent(openEvent);

		#if openfl_pool_events
		Event.__pool.release(openEvent);
		#end

		// A listener of the open event may have closed it, and even loaded something else
		if (closedLoads != __closedLoads) return;

		var onProgress = function(bytesLoaded:Int, bytesTotal:Int):Void
		{
			if (closedLoads == __closedLoads) AudioBuffer_onURLProgress(bytesLoaded, bytesTotal);
		};
		var onComplete = function(buffer:AudioBuffer):Void
		{
			if (closedLoads == __closedLoads) AudioBuffer_onURLLoad(buffer);
		};

		#if (js && html5)
		var defaultLibrary = lime.utils.Assets.getLibrary("default"); // TODO: Improve this

		if (defaultLibrary != null && defaultLibrary.cachedAudioBuffers.exists(url))
		{
			var audioBuffer = defaultLibrary.cachedAudioBuffers.get(url);
			var byteLength = (audioBuffer != null && audioBuffer.data != null) ? audioBuffer.data.byteLength : 0;
			onProgress(byteLength, byteLength);
			onComplete(audioBuffer);
		}
		else
		{
			AudioBuffer.loadFromFile(url)
				.onProgress(onProgress)
				.onComplete(onComplete)
				.onError(function(_)
				{
					onComplete(null);
				});
		}
		#else
		AudioBuffer.loadFromFile(url)
			.onProgress(onProgress)
			.onComplete(onComplete)
			.onError(function(_)
			{
				onComplete(null);
			});
		#end
		#end
	}

	/**
		Load MP3 sound data from a ByteArray object into a Sound object. The data will be read from the current
		ByteArray position and will leave the ByteArray position at the end of the specified bytes length once
		finished. If the MP3 sound data contains ID3 data ID3 events will be dispatched during this function call.

		Where there is no data, for a ByteArray that is `null` or has none left or a length that is not above 0, Flash
		throws an exception, and here an `ioError` event is dispatched.

		@param	bytes
		@param	bytesLength
		@throws	ArgumentError	The ByteArray is shareable, or there are fewer bytes than the length from a position above 0.
							Flash throws it for too few bytes from the start too, and here all of them are used.
	**/
	public function loadCompressedDataFromByteArray(bytes:ByteArray, bytesLength:Int):Void
	{
		var available = bytes != null ? (bytes.length : Int) - (bytes.position : Int) : 0;

		// Flash throws an error where there is no data
		if (bytesLength <= 0 || available <= 0)
		{
			dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
			return;
		}

		if (bytes.shareable)
		{
			throw new ArgumentError("Error #3735: This API cannot accept shared ByteArrays.", 3735);
		}

		if (bytesLength > available)
		{
			if (bytes.position > 0)
			{
				throw new ArgumentError("Error #2084: The AMF encoding of the arguments cannot exceed 40K.", 2084);
			}

			// Flash throws the error here too
			bytesLength = available;
		}

		if (bytes.position > 0 || bytes.length > bytesLength)
		{
			var copy = new ByteArray(bytesLength);
			copy.writeBytes(bytes, bytes.position, bytesLength);
			bytes = copy;
		}

		#if lime
		__buffer = null;
		try
		{
			__buffer = AudioBuffer.fromBytes(bytes);
		}
		// Lime throws on HTML5 when it does not know the format, and gives `null` elsewhere
		catch (e:Dynamic) {}

		if (__buffer == null)
		{
			dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		}
		else
		{
			#if openfl_pool_events
			var openEvent = Event.__pool.get();
			openEvent.type = Event.OPEN;
			#else
			var openEvent = new Event(Event.OPEN);
			#end

			dispatchEvent(openEvent);

			#if openfl_pool_events
			Event.__pool.release(openEvent);
			#end

			#if openfl_pool_events
			var progressEvent = ProgressEvent.__pool.get();
			progressEvent.type = ProgressEvent.PROGRESS;
			progressEvent.bytesLoaded = bytes.length;
			progressEvent.bytesTotal = bytes.length;
			#else
			var progressEvent = new ProgressEvent(ProgressEvent.PROGRESS, false, false, bytes.length, bytes.length);
			#end

			dispatchEvent(progressEvent);

			#if openfl_pool_events
			ProgressEvent.__pool.release(progressEvent);
			#end

			#if openfl_pool_events
			var completeEvent = Event.__pool.get();
			completeEvent.type = Event.COMPLETE;
			#else
			var completeEvent = new Event(Event.COMPLETE);
			#end

			dispatchEvent(completeEvent);

			#if openfl_pool_events
			Event.__pool.release(completeEvent);
			#end
		}
		#else
		dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		#end
	}

	/**
		Creates a new Sound from a file path or web address asynchronously. The file
		load will occur in the background.

		Progress, completion and error callbacks will be dispatched in the current
		thread using callbacks attached to a returned Future object.

		@param	path	A local file path or web address containing a sound
		@returns	A Future Sound
	**/
	public static function loadFromFile(path:String):Future<Sound>
	{
		#if lime
		return AudioBuffer.loadFromFile(path).then(function(audioBuffer)
		{
			return Future.withValue(fromAudioBuffer(audioBuffer));
		});
		#else
		return cast Future.withError("Cannot load audio file");
		#end
	}

	/**
		Creates a new Sound from a set of file paths or web addresses asynchronously.
		The audio backend will choose the first compatible file format, and will load the file
		it selects in the background.

		Progress, completion and error callbacks will be dispatched in the current
		thread using callbacks attached to a returned Future object.

		@param	paths	A set of local file paths or web addresses containing sound
		@returns	A Future Sound
	**/
	public static function loadFromFiles(paths:Array<String>):Future<Sound>
	{
		#if lime
		return AudioBuffer.loadFromFiles(paths).then(function(audioBuffer)
		{
			return Future.withValue(fromAudioBuffer(audioBuffer));
		});
		#else
		return cast Future.withError("Cannot load audio files");
		#end
	}

	/**
		Load PCM 32-bit floating point sound data from a ByteArray object into a Sound object. The data will be read
		from the current ByteArray position and will leave the ByteArray position at the end of the specified sample
		length multiplied by either 1 channel or 2 channels if the stereo flag is set once finished.

		Starting with Flash Player 11.8, the amount of audio data that can be passed to this function is limited. For
		SWF versions >= 21, this function throws an exception if the amount of audio data passed into this function is
		more than 1800 seconds. That is, samples / sampleRate should be less than or equal to 1800. For swf versions <
		21, the runtime fails silently if the amount of audio data passed in is more than 12000 seconds. This is
		provided only for backward compatibility.

		Flash throws an exception if an argument can't be. Here an `ioError` event is dispatched for a ByteArray that is
		`null`, a format other than `"float"` is `"short"`, and there are as many samples as there is data for.

		@param	bytes
		@param	samples
		@param	format
		@param	stereo
		@param	sampleRate
		@throws	ArgumentError	There are too few bytes for the samples from a position above 0.
		@throws	EOFError	There are bytes enough for 16-bit samples but not for floats, from a position above 0.
	**/
	public function loadPCMFromByteArray(bytes:ByteArray, samples:Int, format:String = "float", stereo:Bool = true, sampleRate:Float = 44100):Void
	{
		if (bytes == null)
		{
			dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
			return;
		}

		// Flash throws an error for a format, a number of samples or a sample rate that can't be. Here another format is
		// "short", and there are as many samples as there is data for, also where the number is not above 0.
		var available = (bytes.length : Int) - (bytes.position : Int);
		var bitsPerSample = (format == "float" ? 32 : 16); // "short"
		var channels = (stereo ? 2 : 1);
		var bytesPerSample = channels * Std.int(bitsPerSample / 8);

		if (samples <= 0)
		{
			samples = Std.int(available / bytesPerSample);
		}
		else if (samples > available / bytesPerSample)
		{
			if (bytes.position > 0)
			{
				// Flash first asks for the bytes that 16-bit samples would take, whatever the format is
				if (samples > available / (channels * 2))
				{
					throw new ArgumentError("Error #2084: The AMF encoding of the arguments cannot exceed 40K.", 2084);
				}

				throw new EOFError("Error #2030: End of file was encountered.", 2030);
			}

			samples = Std.int(available / bytesPerSample);
		}

		var bytesLength = samples * bytesPerSample;

		#if !js
		// On JavaScript the array below would take all that a ByteArray has room for
		if (bytes.position > 0 || bytes.length > bytesLength)
		#end
		{
			var copy = new ByteArray(bytesLength);
			copy.endian = bytes.endian;
			copy.writeBytes(bytes, bytes.position, bytesLength);
			bytes = copy;
		}

		#if lime
		if (bitsPerSample == 32 || bytes.endian != LITTLE_ENDIAN)
		{
			// Lime plays samples of 8 and 16 bits, and Flash turns floats into 16 bits as well
			bytes = __toShorts(bytes, samples * channels, bitsPerSample == 32);
			bitsPerSample = 16;
		}

		var audioBuffer = new AudioBuffer();
		audioBuffer.bitsPerSample = bitsPerSample;
		audioBuffer.channels = channels;
		audioBuffer.data = new UInt8Array(bytes);
		audioBuffer.sampleRate = Std.int(sampleRate);

		#if lime_howlerjs
		// The browser only plays files
		audioBuffer.src = AudioBuffer.fromBytes(__toWave(audioBuffer)).src;
		#end

		__buffer = audioBuffer;
		__isPCM = true;

		#if openfl_pool_events
		var openEvent = Event.__pool.get();
		openEvent.type = Event.OPEN;
		#else
		var openEvent = new Event(Event.OPEN);
		#end

		dispatchEvent(openEvent);

		#if openfl_pool_events
		Event.__pool.release(openEvent);
		#end

		#if openfl_pool_events
		var progressEvent = ProgressEvent.__pool.get();
		progressEvent.type = ProgressEvent.PROGRESS;
		progressEvent.bytesLoaded = bytesLength;
		progressEvent.bytesTotal = bytesLength;
		#else
		var progressEvent = new ProgressEvent(ProgressEvent.PROGRESS, false, false, bytesLength, bytesLength);
		#end

		dispatchEvent(progressEvent);

		#if openfl_pool_events
		ProgressEvent.__pool.release(progressEvent);
		#end

		#if openfl_pool_events
		var completeEvent = Event.__pool.get();
		completeEvent.type = Event.COMPLETE;
		#else
		var completeEvent = new Event(Event.COMPLETE);
		#end

		dispatchEvent(completeEvent);

		#if openfl_pool_events
		Event.__pool.release(completeEvent);
		#end
		#else
		dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		#end
	}

	/**
		Generates a new SoundChannel object to play back the sound. This method
		returns a SoundChannel object, which you access to stop the sound and to
		monitor volume.(To control the volume, panning, and balance, access the
		SoundTransform object assigned to the sound channel.)

		@param startTime    The initial position in milliseconds at which playback
							should start.
		@param loops        Defines the number of times a sound loops back to the
							`startTime` value before the sound channel
							stops playback.
		@param sndTransform The initial SoundTransform object assigned to the
							sound channel.
		@return A SoundChannel object, which you use to control the sound. This
				method returns `null` if you have no sound card or if
				you run out of available sound channels. The maximum number of
				sound channels available at once is 32, like in Flash. Set the
				`openfl_max_sound_channels` define to another number to change
				that. The device may still have a lower limit of its own.

		@see [Playing sounds](https://books.openfl.org/openfl-developers-guide/working-with-sound/playing-sounds.html)
	**/
	public function play(startTime:Float = 0.0, loops:Int = 0, sndTransform:SoundTransform = null):SoundChannel
	{
		#if lime
		if (SoundMixer.__soundChannels.length >= SoundMixer.MAX_ACTIVE_CHANNELS)
		{
			return null;
		}

		if (sndTransform == null)
		{
			sndTransform = new SoundTransform();
		}
		else
		{
			sndTransform = sndTransform.clone();
		}

		var audioSource = new AudioSource(__buffer);
		audioSource.offset = Std.int(startTime);
		if (loops > 1) audioSource.loops = loops - 1;

		var soundChannel = new SoundChannel(this, __urlLoading ? null : audioSource, sndTransform);
		if (__urlLoading)
		{
			soundChannel.__pendingAudioSource = audioSource;
			__pendingSoundChannels.push(soundChannel);
		}
		else if (__buffer == null)
		{
			#if (js && html5)
			if (__webAudioContext != null)
			{
				soundChannel.__startSampleData();
			}
			#end
			#if lime_openal
			if (__alAudioContext != null)
			{
				soundChannel.__startSampleData();
			}
			#end
		}
		return soundChannel;
		#else
		return null;
		#end
	}

	// Writes samples as the sound has them, each `repeats` times
	@:noCompletion private function __extractRepeated(target:ByteArray, length:Int, repeats:Int):Float
	{
		var samples:Array<Float> = [];
		var count = Std.int(length / repeats);
		var total = 0;

		while (total < count)
		{
			var read = __readFrames(__extractPosition, Std.int(Math.min(count - total, EXTRACT_BLOCK)), samples);
			if (read == 0) break;

			for (i in 0...read)
			{
				for (j in 0...repeats)
				{
					target.writeFloat(samples[i * 2]);
					target.writeFloat(samples[i * 2 + 1]);
				}
			}

			__extractPosition += read;
			total += read;
		}

		// AIR counts the samples it read, rather than those it wrote, when the sound ends first
		return total < count ? total : total * repeats;
	}

	// Writes samples at 44100 Hz on straight lines between those of the sound. The position counts samples at 44100 Hz.
	@:noCompletion private function __extractConverted(target:ByteArray, length:Int, rate:Int):Float
	{
		var samples:Array<Float> = [];
		var step = rate / EXTRACT_RATE;
		var total = 0;

		while (total < length)
		{
			var count = Std.int(Math.min(length - total, EXTRACT_BLOCK));
			var first = Math.floor(__extractPosition * step);
			var needed = Math.floor((__extractPosition + count - 1) * step) - first + 2;
			var read = __readFrames(first, needed, samples);
			var written = 0;

			while (written < count)
			{
				var position = (__extractPosition + written) * step - first;
				// The last sample is given only when all of it lies in the sound
				if (position + step > read + 0.000001) break;

				var index = Math.floor(position);
				var next = index + 1 < read ? index + 1 : index;
				var part = position - index;

				target.writeFloat(samples[index * 2] + (samples[next * 2] - samples[index * 2]) * part);
				target.writeFloat(samples[index * 2 + 1] + (samples[next * 2 + 1] - samples[index * 2 + 1]) * part);
				written++;
			}

			__extractPosition += written;
			total += written;
			if (written < count) break;
		}

		return total;
	}

	@:noCompletion private static function __toShorts(samples:ByteArray, count:Int, floats:Bool):ByteArray
	{
		var shorts = new ByteArray(count * 2);
		shorts.endian = LITTLE_ENDIAN;
		samples.position = 0;

		for (i in 0...count)
		{
			if (floats)
			{
				// To the nearest, and from halfway to the louder, as in AIR
				var sample = samples.readFloat() * 0x7FFF;
				if (sample > 0x7FFF) sample = 0x7FFF;
				if (sample < -0x8000) sample = -0x8000;
				shorts.writeShort(sample < 0 ? -Math.round(-sample) : Math.round(sample));
			}
			else
			{
				shorts.writeShort(samples.readShort());
			}
		}

		samples.position = 0;
		return shorts;
	}

	#if lime_howlerjs
	@:noCompletion private static function __toWave(buffer:AudioBuffer):ByteArray
	{
		var length = buffer.data.length;
		var frameSize = buffer.channels * 2;
		var wave = new ByteArray(44 + length);
		wave.endian = LITTLE_ENDIAN;
		wave.writeUTFBytes("RIFF");
		wave.writeInt(36 + length);
		wave.writeUTFBytes("WAVEfmt ");
		wave.writeInt(16);
		wave.writeShort(1);
		wave.writeShort(buffer.channels);
		wave.writeInt(buffer.sampleRate);
		wave.writeInt(buffer.sampleRate * frameSize);
		wave.writeShort(frameSize);
		wave.writeShort(16);
		wave.writeUTFBytes("data");
		wave.writeInt(length);
		for (i in 0...length)
			wave.writeByte(buffer.data[i]);
		return wave;
	}
	#end

	@:noCompletion private static function __toFrameCount(value:Float):Int
	{
		// A sound has fewer samples than this, which every target's integers hold
		return value < 0x3FFFFFFF ? Std.int(value) : 0x3FFFFFFF;
	}

	// The rate of what __readFrames() gives, or 0 when there is nothing to read
	@:noCompletion private function __getFrameRate():Int
	{
		#if (js && html5)
		var decoded = __getDecodedBuffer();
		if (decoded != null) return Std.int(decoded.sampleRate);
		#end
		#if (lime >= "8.4.0")
		if (__buffer != null)
		{
			// Null on Neko while the buffer holds nothing
			var rate:Null<Int> = __buffer.sampleRate;
			if (rate != null) return rate;
		}
		#end
		return 0;
	}

	// Puts samples from `position` on into `output`, left and right in turn, from -1 to 1, and gives how many there were
	@:noCompletion private function __readFrames(position:Int, count:Int, output:Array<Float>):Int
	{
		#if (js && html5)
		var decoded = __getDecodedBuffer();
		if (decoded != null)
		{
			var left = decoded.getChannelData(0);
			var right = decoded.numberOfChannels > 1 ? decoded.getChannelData(1) : left;
			if (count > left.length - position) count = left.length - position;
			if (count < 0) count = 0;

			for (i in 0...count)
			{
				output[i * 2] = left[position + i];
				output[i * 2 + 1] = right[position + i];
			}
			return count;
		}
		#end
		#if (lime >= "8.4.0")
		if (__buffer != null)
		{
			var channels = __buffer.channels;
			var sampleSize = __buffer.bitsPerSample >> 3;
			var frameSize = channels * sampleSize;
			var bytes = Bytes.alloc(count * frameSize);
			var read = __buffer.readSamples(position, count, bytes);
			// A mono sound is heard on both sides, and sides past the second are left out
			var second = channels > 1 ? sampleSize : 0;

			for (i in 0...read)
			{
				output[i * 2] = __readSample(bytes, i * frameSize, sampleSize);
				output[i * 2 + 1] = __readSample(bytes, i * frameSize + second, sampleSize);
			}
			return read;
		}
		#end
		return 0;
	}

	#if (lime >= "8.4.0")
	@:noCompletion private static function __readSample(bytes:Bytes, position:Int, sampleSize:Int):Float
	{
		return switch (sampleSize)
		{
			case 1: (bytes.get(position) - 128) / 128;
			case 2:
				var value = bytes.getUInt16(position);
				(value >= 0x8000 ? value - 0x10000 : value) / 0x8000;
			default: bytes.getFloat(position);
		}
	}
	#end

	#if (js && html5)
	// Howler decodes a sound into a buffer that it only gives to the nodes it plays
	@:noCompletion private function __getDecodedBuffer():js.html.audio.AudioBuffer
	{
		#if lime_howlerjs
		// loadPCMFromByteArray() leaves the samples beside the file it makes of them
		if (__buffer != null && __buffer.data != null) return null;

		var howl:Dynamic = __buffer != null ? __buffer.src : null;
		if (howl == null || !Howler.usingWebAudio || howl.state() != "loaded") return null;

		if (__decodedFrom != howl)
		{
			__decodedFrom = howl;
			__decodedBuffer = null;
			var node:Dynamic = Howler.ctx.createGain();
			howl._refreshBuffer({_node: node, _loop: false, _rate: 1});
			if (node.bufferSource != null) __decodedBuffer = node.bufferSource.buffer;
		}
		return __decodedBuffer;
		#else
		return null;
		#end
	}
	#end

	#if (js && html5)
	private function get_sampleRate():Int
	{
		return Std.int(__webAudioContext.sampleRate);
	}
	#end

	#if lime_openal
	private function get_sampleRate():Int
	{
		return 44100;
	}
	#end

	// Get & Set Methods
	@:noCompletion private function get_id3():ID3Info
	{
		return new ID3Info();
	}

	@:noCompletion private function get_length():Int
	{
		#if lime
		if (__buffer != null)
		{
			#if (lime >= "8.4.0")
			return Std.int(__buffer.duration);
			#else
			if (__buffer.data != null)
			{
				var samples = (__buffer.data.length * 8.0) / (__buffer.channels * __buffer.bitsPerSample);
				return Std.int(samples / __buffer.sampleRate * 1000);
			}
			#if (js && html5 && howlerjs)
			return Std.int(__buffer.src.duration() * 1000);
			#else
			if (__buffer.__srcVorbisFile != null)
			{
				var samples = Int64.toInt(__buffer.__srcVorbisFile.pcmTotal());
				return Std.int(samples / __buffer.sampleRate * 1000);
			}
			else
			{
				return 0;
			}
			#end
			#end
		}
		#end

		return 0;
	}

	// Event Handlers
	#if lime
	@:noCompletion private function AudioBuffer_onURLLoad(buffer:AudioBuffer):Void
	{
		__urlLoading = false;
		if (buffer == null)
		{
			// They would keep their places among all channels for ever
			__stopPendingSoundChannels();
			dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		}
		else
		{
			__buffer = buffer;
			var closedLoads = __closedLoads;
			var waiting = __pendingSoundChannels.copy();
			var byteLength = 1;
			if (__buffer.data != null)
			{
				byteLength = __buffer.data.length;
			}

			#if openfl_pool_events
			var progressEvent = ProgressEvent.__pool.get();
			progressEvent.type = ProgressEvent.PROGRESS;
			progressEvent.bytesLoaded = byteLength;
			progressEvent.bytesTotal = byteLength;
			#else
			var progressEvent = new ProgressEvent(ProgressEvent.PROGRESS, false, false, byteLength, byteLength);
			#end

			dispatchEvent(progressEvent);

			#if openfl_pool_events
			ProgressEvent.__pool.release(progressEvent);
			#end

			// A listener may have closed it
			if (closedLoads != __closedLoads) return;

			#if openfl_pool_events
			var completeEvent = Event.__pool.get();
			completeEvent.type = Event.COMPLETE;
			#else
			var completeEvent = new Event(Event.COMPLETE);
			#end

			dispatchEvent(completeEvent);

			#if openfl_pool_events
			Event.__pool.release(completeEvent);
			#end

			for (soundChannel in waiting)
			{
				// Those that were stopped since then, by a listener as well, are gone
				if (!__pendingSoundChannels.remove(soundChannel)) continue;

				var audioSource = soundChannel.__pendingAudioSource;
				soundChannel.__pendingAudioSource = null;
				audioSource.buffer = buffer;
				// ideally, Lime would call init() when setting buffer,
				// similar to how it does in the AudioSource constructor
				@:privateAccess audioSource.init();
				soundChannel.__initAudioSource(audioSource);
			}
		}
	}

	@:noCompletion private function __stopPendingSoundChannels():Void
	{
		// stop() takes each out of the list
		for (soundChannel in __pendingSoundChannels.copy())
		{
			soundChannel.stop();
		}
	}

	@:noCompletion private function AudioBuffer_onURLProgress(bytesLoaded:Int, bytesTotal:Int)
	{
		#if openfl_pool_events
		var progressEvent = ProgressEvent.__pool.get();
		progressEvent.type = ProgressEvent.PROGRESS;
		progressEvent.bytesLoaded = bytesLoaded;
		progressEvent.bytesTotal = bytesTotal;
		#else
		var progressEvent = new ProgressEvent(ProgressEvent.PROGRESS, false, false, bytesLoaded, bytesTotal);
		#end

		dispatchEvent(progressEvent);

		#if openfl_pool_events
		ProgressEvent.__pool.release(progressEvent);
		#end
	}
	#end
}
#else
typedef Sound = flash.media.Sound;
#end
