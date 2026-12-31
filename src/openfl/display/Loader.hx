package openfl.display;

#if !flash
import openfl.display._internal.AssetManifestLoader;
import openfl.display._internal.BitmapDataLoader;
import openfl.display._internal.ScriptLoader;
#if (!flash_doc_gen || air_doc_gen)
import openfl.desktop.IFilePromise;
#end
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.events.AsyncErrorEvent;
import openfl.events.Event;
import openfl.events.IEventDispatcher;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.events.SecurityErrorEvent;
import openfl.events.UncaughtErrorEvents;
import openfl.net.URLRequest;
import openfl.system.LoaderContext;
import openfl.utils.Assets;
import openfl.utils.AssetLibrary;
import openfl.utils.ByteArray;
import openfl.utils.Future;

/**
	The Loader class is used to load SWF files or image (JPG, PNG, or GIF)
	files. Use the `load()` method to initiate loading. The loaded
	display object is added as a child of the Loader object.

	Use the URLLoader class to load text or binary data.

	The Loader class overrides the following methods that it inherits,
	because a Loader object can only have one child display object - the
	display object that it loads. Calling the following methods throws an
	exception: `addChild()`, `addChildAt()`,
	`removeChild()`, `removeChildAt()`, and
	`setChildIndex()`. To remove a loaded display object, you must
	remove the _Loader_ object from its parent DisplayObjectContainer
	child array.

	**Note:** The ActionScript 2.0 MovieClipLoader and LoadVars classes
	are not used in OpenFL. The Loader and URLLoader classes replace them.

	When you use the Loader class, consider the Flash Player and Adobe AIR
	security model:

	* You can load content from any accessible source.
	* Loading is not allowed if the calling SWF file is in a network
	sandbox and the file to be loaded is local.
	* If the loaded content is a SWF file written with ActionScript 3.0, it
	cannot be cross-scripted by a SWF file in another security sandbox unless
	that cross-scripting arrangement was approved through a call to the
	`System.allowDomain()` or the
	`System.allowInsecureDomain()` method in the loaded content
	file.
	* If the loaded content is an AVM1 SWF file (written using ActionScript
	1.0 or 2.0), it cannot be cross-scripted by an AVM2 SWF file (written using
	ActionScript 3.0). However, you can communicate between the two SWF files
	by using the LocalConnection class.
	* If the loaded content is an image, its data cannot be accessed by a
	SWF file outside of the security sandbox, unless the domain of that SWF
	file was included in a URL policy file at the origin domain of the
	image.
	* Movie clips in the local-with-file-system sandbox cannot script movie
	clips in the local-with-networking sandbox, and the reverse is also
	prevented.
	* You cannot connect to commonly reserved ports. For a complete list of
	blocked ports, see "Restricting Networking APIs" in the _OpenFL
	Developer's Guide_.

	However, in AIR, content in the `application` security
	sandbox (content installed with the AIR application) are not restricted by
	these security limitations.

	For more information related to security, see the Flash Player Developer
	Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).

	When loading a SWF file from an untrusted source (such as a domain other
	than that of the Loader object's root SWF file), you may want to define a
	mask for the Loader object, to prevent the loaded content (which is a child
	of the Loader object) from drawing to portions of the Stage outside of that
	mask, as shown in the following code:

	@see [Loading display content dynamically](https://books.openfl.org/openfl-developers-guide/display-programming/loading-display-content-dynamically/)
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.LoaderInfo)
@:access(openfl.events.Event)
@:access(openfl.net.URLRequest)
class Loader extends DisplayObjectContainer
{
	@:noCompletion private static var __registeredLoaders:Array<IDisplayObjectLoader>;

	/**
		Contains the root display object of the SWF file or image(JPG, PNG, or
		GIF) file that was loaded by using the `load()` or
		`loadBytes()` methods.

		@throws SecurityError The loaded SWF file or image file belongs to a
							  security sandbox to which you do not have access.
							  For a loaded SWF file, you can avoid this situation
							  by having the file call the
							  `Security.allowDomain()` method or by
							  having the loading file specify a
							  `loaderContext` parameter with its
							  `securityDomain` property set to
							  `SecurityDomain.currentDomain` when you
							  call the `load()` or
							  `loadBytes()` method.
	**/
	public var content(default, null):DisplayObject;

	/**
		Returns a LoaderInfo object corresponding to the object being loaded.
		LoaderInfo objects are shared between the Loader object and the loaded
		content object. The LoaderInfo object supplies loading progress
		information and statistics about the loaded file.

		Events related to the load are dispatched by the LoaderInfo object
		referenced by the `contentLoaderInfo` property of the Loader
		object. The `contentLoaderInfo` property is set to a valid
		LoaderInfo object, even before the content is loaded, so that you can add
		event listeners to the object prior to the load.

		To detect uncaught errors that happen in a loaded SWF, use the
		`Loader.uncaughtErrorEvents` property, not the
		`Loader.contentLoaderInfo.uncaughtErrorEvents` property.
	**/
	public var contentLoaderInfo(default, null):LoaderInfo;

	/**
		An object that dispatches an uncaughtError event when an unhandled error occurs in
		the SWF that's loaded by this Loader object. An uncaught error happens when an
		error is thrown outside of any `try..catch` blocks or when an ErrorEvent object is
		dispatched with no registered listeners.

		Note that a Loader object's `uncaughtErrorEvents` property dispatches events that
		bubble through it, not events that it dispatches directly. It never dispatches an
		`uncaughtErrorEvent` in the target phase. It only dispatches the event in the
		capture and bubbling phases. To detect an uncaught error in the current SWF (the
		SWF in which the Loader object is defined) use the `LoaderInfo.uncaughtErrorEvents`
		property instead.

		If the content loaded by the Loader object is an AVM1 (ActionScript 2) SWF file,
		uncaught errors in the AVM1 SWF file do not result in an `uncaughtError` event.
	**/
	public var uncaughtErrorEvents(default, null):UncaughtErrorEvents;

	// Counts what is loaded, so that a loadBytes() in progress knows whether something else came after it
	@:noCompletion private var __bytesCount:Int = 0;
	// How often close() has ended what was in progress, so that a load knows whether that was itself
	@:noCompletion private var __closeCount:Int = 0;
	@:noCompletion private var __library:AssetLibrary;
	// The loads in progress that close() can end
	@:noCompletion private var __loadCount:Int = 0;
	@:noCompletion private var __unloaded:Bool;

	@:noCompletion private static function __init__()
	{
		#if openfljs inline #end Loader.__registerDefaultLoaders();
	}

	/**
		Creates a Loader object that you can use to load files, such as SWF, JPEG,
		GIF, or PNG files. Call the `load()` method to load the asset
		as a child of the Loader instance. You can then add the Loader object to
		the display list (for instance, by using the `addChild()`
		method of a DisplayObjectContainer instance). The asset appears on the
		Stage as it loads.

		You can also use a Loader instance "offlist," that is without adding it
		to a display object container on the display list. In this mode, the
		Loader instance might be used to load a SWF file that contains additional
		modules of an application.

		To detect when the SWF file is finished loading, you can use the events
		of the LoaderInfo object associated with the
		`contentLoaderInfo` property of the Loader object. At that
		point, the code in the module SWF file can be executed to initialize and
		start the module. In the offlist mode, a Loader instance might also be
		used to load a SWF file that contains components or media assets. Again,
		you can use the LoaderInfo object event notifications to detect when the
		components are finished loading. At that point, the application can start
		using the components and media assets in the library of the SWF file by
		instantiating the ActionScript 3.0 classes that represent those components
		and assets.

		To determine the status of a Loader object, monitor the following
		events that the LoaderInfo object associated with the
		`contentLoaderInfo` property of the Loader object:

		* The `open` event is dispatched when loading begins.
		* The `ioError` or `securityError` event is
		dispatched if the file cannot be loaded or if an error occured during the
		load process.
		* The `progress` event fires continuously while the file is
		being loaded.
		* The `complete` event is dispatched when a file completes
		downloading, but before the loaded movie clip's methods and properties are
		available.
		* The `init` event is dispatched after the properties and
		methods of the loaded SWF file are accessible, so you can begin
		manipulating the loaded SWF file. This event is dispatched before the
		`complete` handler. In streaming SWF files, the
		`init` event can occur significantly earlier than the
		`complete` event. For most purposes, use the `init`
		handler.

	**/
	public function new()
	{
		super();

		// Perhaps there should be a LOADER drawable type to make this clearer.
		__drawableType = SPRITE;
		contentLoaderInfo = LoaderInfo.create(this);
		uncaughtErrorEvents = contentLoaderInfo.uncaughtErrorEvents;
		__unloaded = true;
	}

	@:noCompletion private static function __registerDefaultLoaders():Void
	{
		var loaders = [new BitmapDataLoader(), new ScriptLoader(), new AssetManifestLoader()];

		if (__registeredLoaders == null)
		{
			__registeredLoaders = loaders;
		}
		else
		{
			__registeredLoaders = loaders.concat(__registeredLoaders);
		}
	}

	public override function addChild(child:DisplayObject):DisplayObject
	{
		throw new Error("Error #2069: The Loader class does not implement this method.", 2069);
		return null;
	}

	public override function addChildAt(child:DisplayObject, index:Int):DisplayObject
	{
		throw new Error("Error #2069: The Loader class does not implement this method.", 2069);
		return null;
	}

	/**
		Cancels a `load()` method operation that is currently in
		progress for the Loader instance.

		No more events are dispatched for that operation, and the Loader has no
		content. A load that is complete is not changed, and content that was
		given to `loadBytes()` is still displayed. If nothing is being loaded,
		calling this method has no effect, where Adobe AIR throws an error.

	**/
	public function close():Void
	{
		__closeLoad();
	}

	/**
		Loads a SWF, JPEG, progressive JPEG, unanimated GIF, or PNG file into an
		object that is a child of this Loader object. If you load an animated GIF
		file, only the first frame is displayed. As the Loader object can contain
		only a single child, issuing a subsequent `load()` request
		terminates the previous request, if still pending, and commences a new
		load.

		**Note**: In AIR 1.5 and Flash Player 10, the maximum size for a
		loaded image is 8,191 pixels in width or height, and the total number of
		pixels cannot exceed 16,777,215 pixels.(So, if an loaded image is 8,191
		pixels wide, it can only be 2,048 pixels high.) In Flash Player 9 and
		earlier and AIR 1.1 and earlier, the limitation is 2,880 pixels in height
		and 2,880 pixels in width.

		A SWF file or image loaded into a Loader object inherits the position,
		rotation, and scale properties of the parent display objects of the Loader
		object.

		Use the `unload()` method to remove movies or images loaded
		with this method, or to cancel a load operation that is in progress.

		You can prevent a SWF file from using this method by setting the
		`allowNetworking` parameter of the the `object` and
		`embed` tags in the HTML page that contains the SWF
		content.

		When you use this method, consider the Flash Player security model,
		which is described in the Loader class description.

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
		(according to the RFC2046 standard). If the syntax appears to be invalid,
		the POST operation is subject to the security rules applied to
		uploads.

		For more information related to security, see the Flash Player
		Developer Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).

		@param request The absolute or relative URL of the SWF, JPEG, GIF, or PNG
					   file to be loaded. A relative path must be relative to the
					   main SWF file. Absolute URLs must include the protocol
					   reference, such as http:// or file:///. Filenames cannot
					   include disk drive specifications.
		@param context A LoaderContext object, which has properties that define
					   the following:

						* Whether or not to check for the existence of a policy
					   file upon loading the object
						* The ApplicationDomain for the loaded object
						* The SecurityDomain for the loaded object
						* The ImageDecodingPolicy for the loaded image
					   object

					   If the `context` parameter is not specified
					   or refers to a null object, the loaded content remains in
					   its own security domain.

					   For complete details, see the description of the
					   properties in the [LoaderContext](../system/LoaderContext.html)
					   class.
		@throws IOError               The `digest` property of the
									  `request` object is not
									  `null`. You should only set the
									  `digest` property of a URLRequest
									  object when calling the
									  `URLLoader.load()` method when
									  loading a SWZ file (an Adobe platform
									  component).
		@throws IllegalOperationError If the `requestedContentParent`
									  property of the `context`
									  parameter is a `Loader`.
		@throws IllegalOperationError If the `LoaderContext.parameters`
									  parameter is set to non-null and has some
									  values which are not Strings.
		@throws SecurityError         The value of
									  `LoaderContext.securityDomain`
									  must be either `null` or
									  `SecurityDomain.currentDomain`.
									  This reflects the fact that you can only
									  place the loaded media in its natural
									  security sandbox or your own (the latter
									  requires a policy file).
		@throws SecurityError         Local SWF files may not set
									  LoaderContext.securityDomain to anything
									  other than `null`. It is not
									  permitted to import non-local media into a
									  local sandbox, or to place other local media
									  in anything other than its natural sandbox.
		@throws SecurityError         You cannot connect to commonly reserved
									  ports. For a complete list of blocked ports,
									  see "Restricting Networking APIs" in the
									  _OpenFL Developer's Guide_.
		@throws SecurityError         If the `applicationDomain` or
									  `securityDomain` properties of
									  the `context` parameter are from
									  a disallowed domain.
		@throws SecurityError         If a local SWF file is attempting to use the
									  `securityDomain` property of the
									  `context` parameter.
		@event asyncError    Dispatched by the `contentLoaderInfo`
							 object if the
							 `LoaderContext.requestedContentParent`
							 property has been specified and it is not possible to
							 add the loaded content as a child to the specified
							 DisplayObjectContainer. This could happen if the
							 loaded content is a
							 `openfl.display.AVM1Movie` or if the
							 `addChild()` call to the
							 requestedContentParent throws an error.
		@event complete      Dispatched by the `contentLoaderInfo`
							 object when the file has completed loading. The
							 `complete` event is always dispatched
							 after the `init` event.
		@event httpStatus    Dispatched by the `contentLoaderInfo`
							 object when a network request is made over HTTP and
							 Flash Player can detect the HTTP status code.
		@event init          Dispatched by the `contentLoaderInfo`
							 object when the properties and methods of the loaded
							 SWF file are accessible. The `init` event
							 always precedes the `complete` event.
		@event ioError       Dispatched by the `contentLoaderInfo`
							 object when an input or output error occurs that
							 causes a load operation to fail.
		@event open          Dispatched by the `contentLoaderInfo`
							 object when the loading operation starts.
		@event progress      Dispatched by the `contentLoaderInfo`
							 object as data is received while load operation
							 progresses.
		@event securityError Dispatched by the `contentLoaderInfo`
							 object if a SWF file in the local-with-filesystem
							 sandbox attempts to load content in the
							 local-with-networking sandbox, or vice versa.
		@event securityError Dispatched by the `contentLoaderInfo`
							 object if the
							 `LoaderContext.requestedContentParent`
							 property has been specified and the security sandbox
							 of the
							 `LoaderContext.requestedContentParent`
							 does not have access to the loaded SWF.
		@event unload        Dispatched by the `contentLoaderInfo`
							 object when a loaded object is removed.
	**/
	public function load(request:URLRequest, context:LoaderContext = null):Void
	{
		if (request == null)
		{
			throw new TypeError("Error #2007: Parameter request must be non-null.", 2007);
		}

		request.__checkDigest();
		var parent = __getRequestedParent(context);
		var parameters = __copyParameters(context);

		// With a content type, a request without a URL goes on to the loader for it, where Flash refuses it
		if (request.url == null && (request.contentType == null || request.contentType == ""))
		{
			throw new TypeError("Error #2007: Parameter url must be non-null.", 2007);
		}

		__makeWay(parameters);

		var closeCount = __closeCount;
		__loadCount++;

		var openEvent:Event = new Event(Event.OPEN);
		contentLoaderInfo.dispatchEvent(openEvent);

		if (closeCount != __closeCount) return;

		// there is none without a window
		var loaderInfo = Lib.current.loaderInfo;
		if (loaderInfo != null) contentLoaderInfo.loaderURL = loaderInfo.url;
		contentLoaderInfo.url = request.url;
		__unloaded = false;

		if (request.contentType == null || request.contentType == "")
		{
			var extension = "";
			var path = request.url;

			var queryIndex = path.indexOf("?");
			if (queryIndex > -1)
			{
				path = path.substring(0, queryIndex);
			}

			while (StringTools.endsWith(path, "/"))
			{
				path = path.substring(0, path.length - 1);
			}

			if (StringTools.endsWith(path, ".bundle"))
			{
				path += "/library.json";

				if (queryIndex > -1)
				{
					request.url = path + request.url.substring(queryIndex);
				}
				else
				{
					request.url = path;
				}
			}

			var extIndex = path.lastIndexOf(".");
			if (extIndex > -1)
			{
				extension = path.substring(extIndex + 1);
			}

			contentLoaderInfo.contentType = switch (extension)
			{
				case "json": "application/json";
				case "swf": "application/x-shockwave-flash";
				case "jpg", "jpeg": "image/jpeg";
				case "png": "image/png";
				case "gif": "image/gif";
				case "js": "application/javascript";
				default:
					"application/x-www-form-urlencoded"; /*throw "Unrecognized file " + request.url;*/
			}
		}
		else
		{
			contentLoaderInfo.contentType = request.contentType;
		}

		var future:Future<DisplayObject> = null;
		var i = __registeredLoaders.length;
		var loader:IDisplayObjectLoader = null;

		while (i > 0)
		{
			i--;
			loader = __registeredLoaders[i];
			future = loader.load(request, context, contentLoaderInfo);
			if (future != null) break;
		}

		if (future != null)
		{
			future.onComplete(function(content)
			{
				if (__endLoad(closeCount)) Loader_onComplete(content, parent);
			});
			future.onProgress(function(bytesLoaded, bytesTotal)
			{
				if (closeCount == __closeCount) Loader_onProgress(bytesLoaded, bytesTotal);
			});
			future.onError(function(error)
			{
				if (__endLoad(closeCount)) Loader_onError(error);
			});
		}
		else if (__endLoad(closeCount))
		{
			__dispatchError("No DisplayObject loader found");
		}
	}

	/**
		Loads from binary data stored in a ByteArray object.

		The `loadBytes()` method is asynchronous. You must wait for
		the "init" event before accessing the properties of a loaded object.

		When you use this method, consider the Flash Player security model,
		which is described in the Loader class description.

		@param bytes   A ByteArray object. The contents of the ByteArray can be
					   any of the file formats supported by the Loader class: SWF,
					   GIF, JPEG, or PNG.
		@param context A LoaderContext object. Only the
					   `applicationDomain` property of the
					   LoaderContext object applies; the
					   `checkPolicyFile` and
					   `securityDomain` properties of the LoaderContext
					   object do not apply.

					   If the `context` parameter is not specified
					   or refers to a null object, the content is loaded into the
					   current security domain -  a process referred to as "import
					   loading" in Flash Player security documentation.
					   Specifically, if the loading SWF file trusts the remote SWF
					   by incorporating the remote SWF into its code, then the
					   loading SWF can import it directly into its own security
					   domain.

					   For more information related to security, see the Flash
					   Player Developer Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).
		@throws ArgumentError         The ByteArray is `shareable` (#3735).
		@throws IllegalOperationError If the `checkPolicyFile` or
									  `securityDomain` property of the
									  `context` parameter are non-null.
		@throws IllegalOperationError If the `requestedContentParent`
									  property of the `context`
									  parameter is a `Loader`.
		@throws IllegalOperationError If the `LoaderContext.parameters`
									  parameter is set to non-null and has some
									  values which are not Strings.
		@throws SecurityError         If the provided
									  `applicationDomain` property of
									  the `context` property is from a
									  disallowed domain.
		@throws SecurityError         You cannot connect to commonly reserved
									  ports. For a complete list of blocked ports,
									  see "Restricting Networking APIs" in the
									  _OpenFL Developer's Guide_.
		@event asyncError    Dispatched by the `contentLoaderInfo`
							 object if the
							 `LoaderContext.requestedContentParent`
							 property has been specified and it is not possible to
							 add the loaded content as a child to the specified
							 DisplayObjectContainer. This could happen if the
							 loaded content is a
							 `openfl.display.AVM1Movie` or if the
							 `addChild()` call to the
							 requestedContentParent throws an error.
		@event complete      Dispatched by the `contentLoaderInfo`
							 object when the operation is complete. The
							 `complete` event is always dispatched
							 after the `init` event.
		@event init          Dispatched by the `contentLoaderInfo`
							 object when the properties and methods of the loaded
							 data are accessible. The `init` event
							 always precedes the `complete` event.
		@event ioError       Dispatched by the `contentLoaderInfo`
							 object when the runtime cannot parse the data in the
							 byte array.
		@event open          Dispatched by the `contentLoaderInfo`
							 object when the operation starts.
		@event progress      Dispatched by the `contentLoaderInfo`
							 object as data is transfered in memory.
		@event securityError Dispatched by the `contentLoaderInfo`
							 object if the
							 `LoaderContext.requestedContentParent`
							 property has been specified and the security sandbox
							 of the
							 `LoaderContext.requestedContentParent`
							 does not have access to the loaded SWF.
		@event unload        Dispatched by the `contentLoaderInfo`
							 object when a loaded object is removed.
	**/
	public function loadBytes(buffer:ByteArray, context:LoaderContext = null):Void
	{
		var parameters = __copyParameters(context);

		// Nothing at all, which Flash refuses, is loaded like any other bytes that are no picture
		if (buffer != null && buffer.shareable)
		{
			throw new ArgumentError("Error #3735: This API cannot accept shared ByteArrays.", 3735);
		}

		var parent = __getRequestedParent(context);

		__makeWay(parameters);
		__unloaded = false;

		if (buffer != null && buffer.length > 0)
		{
			// A listener can load something else
			var bytesCount = __bytesCount;
			Loader_onProgress(0, buffer.length);
			if (bytesCount != __bytesCount) return;
			Loader_onProgress(buffer.length, buffer.length);
			if (bytesCount != __bytesCount) return;
		}

		__loadBytes(buffer, context, parent);
	}

	#if (!flash_doc_gen || air_doc_gen)
	/**
		Loads from the data of a file promise.

		The `open()` method of the promise is called, and its data is read. If
		the `isAsync` property of the promise is `false`, all of the data is read
		during the call. Otherwise, the object that `open()` returned must
		dispatch `progress` or `socketData` events when there is data to read, and
		a `complete` or `close` event at the end of the data. What has been loaded
		can be used after the `complete` event, as with `loadBytes()`.

		The `close()` and `reportError()` methods of the promise are not called.
		Errors are dispatched by the `contentLoaderInfo` object.

		_OpenFL target support:_ When targeting AIR on Windows, a promise that is
		asynchronous throws an error.

		@param promise The promise whose data is to be loaded. It can be any
					   of the file formats supported by the Loader class.
		@param context A LoaderContext object, as with `loadBytes()`.
		@throws ArgumentError         The `promise` parameter is `null` (#2007).
		@throws IllegalOperationError If the `requestedContentParent`
									  property of the `context`
									  parameter is a `Loader`.
		@throws IllegalOperationError If the `LoaderContext.parameters`
									  parameter is set to non-null and has some
									  values which are not Strings.
		@event complete      Dispatched by the `contentLoaderInfo`
							 object when the operation is complete.
		@event ioError       Dispatched by the `contentLoaderInfo`
							 object when the promise has no data, or data that
							 cannot be loaded.
		@event open          Dispatched by the `contentLoaderInfo`
							 object when the operation starts.
		@event progress      Dispatched by the `contentLoaderInfo`
							 object as data is read. The total number of bytes
							 is 0 until all of the data was read.
		@event securityError Dispatched by the `contentLoaderInfo`
							 object when the object that `open()` returned
							 dispatches this event.
	**/
	public function loadFilePromise(promise:IFilePromise, context:LoaderContext = null):Void
	{
		if (promise == null)
		{
			throw new ArgumentError("Error #2007: Parameter promise must be non-null.", 2007);
		}

		var parameters = __copyParameters(context);
		var parent = __getRequestedParent(context);

		__makeWay(parameters);

		var closeCount = __closeCount;
		var bytesCount = __bytesCount;
		__loadCount++;
		contentLoaderInfo.dispatchEvent(new Event(Event.OPEN));

		if (closeCount != __closeCount) return;

		__unloaded = false;

		var isAsync = promise.isAsync;
		if (!isAsync) __endLoad(closeCount);

		var input = promise.open();

		if (input == null)
		{
			if (isAsync) __endLoad(closeCount);
			__dispatchError(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, "Error #2032: Stream Error.", 2032));
			return;
		}

		var bytes = new ByteArray();

		function read():Void
		{
			if (input.bytesAvailable > 0) input.readBytes(bytes, bytes.length);
			Loader_onProgress(bytes.length, 0);
		}

		function finish():Void
		{
			// A listener can load something else
			if (bytesCount != __bytesCount) return;
			Loader_onProgress(bytes.length, bytes.length);
			if (bytesCount != __bytesCount) return;
			bytes.position = 0;
			__loadBytes(bytes, context, parent);
		}

		if (!isAsync)
		{
			read();
			finish();
			return;
		}

		var dispatcher:IEventDispatcher = cast input;
		var onProgress:ProgressEvent->Void = null;
		var onComplete:Event->Void = null;
		var onError:Event->Void = null;

		function removeListeners():Void
		{
			dispatcher.removeEventListener(ProgressEvent.PROGRESS, onProgress);
			dispatcher.removeEventListener(ProgressEvent.SOCKET_DATA, onProgress);
			dispatcher.removeEventListener(Event.COMPLETE, onComplete);
			dispatcher.removeEventListener(Event.CLOSE, onComplete);
			dispatcher.removeEventListener(IOErrorEvent.IO_ERROR, onError);
			dispatcher.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, onError);
		}

		onProgress = function(_)
		{
			if (closeCount == __closeCount) read();
			else
				removeListeners();
		};
		onComplete = function(_)
		{
			removeListeners();
			if (!__endLoad(closeCount)) return;
			if (input.bytesAvailable > 0) read();
			finish();
		};
		onError = function(event)
		{
			removeListeners();
			if (__endLoad(closeCount)) __dispatchError(event);
		};

		dispatcher.addEventListener(ProgressEvent.PROGRESS, onProgress);
		dispatcher.addEventListener(ProgressEvent.SOCKET_DATA, onProgress);
		dispatcher.addEventListener(Event.COMPLETE, onComplete);
		dispatcher.addEventListener(Event.CLOSE, onComplete);
		dispatcher.addEventListener(IOErrorEvent.IO_ERROR, onError);
		dispatcher.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onError);
	}
	#end

	@:noCompletion private function __loadBytes(buffer:ByteArray, context:LoaderContext, parent:DisplayObjectContainer):Void
	{
		var future:Future<DisplayObject> = null;
		var i = __registeredLoaders.length;
		var loader:IDisplayObjectLoader = null;

		while (i > 0)
		{
			i--;
			loader = __registeredLoaders[i];
			future = loader.loadBytes(buffer, context, contentLoaderInfo);
			if (future != null) break;
		}

		if (future != null)
		{
			var bytesCount = __bytesCount;
			future.onComplete(function(content)
			{
				if (bytesCount == __bytesCount) Loader_onComplete(content, parent);
			});
			future.onProgress(function(bytesLoaded, bytesTotal)
			{
				if (bytesCount == __bytesCount) Loader_onProgress(bytesLoaded, bytesTotal);
			});
			future.onError(function(error)
			{
				if (bytesCount == __bytesCount) Loader_onError(error);
			});
		}
		else
		{
			__dispatchError("No DisplayObject loader found");
		}
	}

	/**
		Registers an IDisplayObjectLoader which customizes the loading behavior of
		supported URL requests. Each loader is called in chronological order, starting
		with the most recently registered.

		Only one IDisplayObjectLoader is used across multiple requests.
	**/
	public static function registerLoader(loader:IDisplayObjectLoader):Void
	{
		if (loader == null) return;
		if (__registeredLoaders == null) __registeredLoaders = [];
		__registeredLoaders.remove(loader);
		__registeredLoaders.push(loader);
	}

	public override function removeChild(child:DisplayObject):DisplayObject
	{
		// TODO: Allow `displayObjectContainer.addChild(loader.content)` without
		// the following work-around
		if (child == content)
		{
			return __removeChild(content);
		}
		else
		{
			throw new Error("Error #2069: The Loader class does not implement this method.", 2069);
			return null;
		}
	}

	public override function removeChildAt(index:Int):DisplayObject
	{
		throw new Error("Error #2069: The Loader class does not implement this method.", 2069);
		return null;
	}

	public override function setChildIndex(child:DisplayObject, index:Int):Void
	{
		throw new Error("Error #2069: The Loader class does not implement this method.", 2069);
	}

	/**
		Removes a child of this Loader object that was loaded by using the
		`load()` method. The `property` of the associated
		LoaderInfo object is reset to `null`. The child is not
		necessarily destroyed because other objects might have references to it;
		however, it is no longer a child of the Loader object.

		As a best practice, before you unload a child SWF file, you should
		explicitly close any streams in the child SWF file's objects, such as
		LocalConnection, NetConnection, NetStream, and Sound objects. Otherwise,
		audio in the child SWF file might continue to play, even though the child
		SWF file was unloaded. To close streams in the child SWF file, add an
		event listener to the child that listens for the `unload`
		event. When the parent calls `Loader.unload()`, the
		`unload` event is dispatched to the child. The following code
		shows how you might do this:

		```
		function closeAllStreams(evt:Event) {
			myNetStream.close();
			mySound.close();
			myNetConnection.close();
			myLocalConnection.close();
		}
		myMovieClip.loaderInfo.addEventListener(Event.UNLOAD,
		closeAllStreams);
		```
	**/
	public function unload():Void
	{
		if (!__unloaded)
		{
			var hadContent = content != null;

			if (content != null && content.parent == this)
			{
				__removeChild(content);
			}

			if (__library != null)
			{
				Assets.unloadLibrary(contentLoaderInfo.url);
				__library = null;
			}

			if (content != null && content.__loaderInfo == contentLoaderInfo)
			{
				content.__loaderInfo = null;
			}

			content = null;
			contentLoaderInfo.url = null;
			contentLoaderInfo.contentType = null;
			contentLoaderInfo.content = null;
			contentLoaderInfo.bytesLoaded = 0;
			contentLoaderInfo.bytesTotal = 0;
			// Not known, so that the next content sets them
			contentLoaderInfo.width = -1;
			contentLoaderInfo.height = -1;
			contentLoaderInfo.parameters = {};
			contentLoaderInfo.__childSandboxBridge = null;
			__unloaded = true;

			if (!hadContent) return;

			#if openfl_pool_events
			var unloadEvent = Event.__pool.get();
			unloadEvent.type = Event.UNLOAD;
			#else
			var unloadEvent = new Event(Event.UNLOAD);
			#end

			contentLoaderInfo.dispatchEvent(unloadEvent);

			#if openfl_pool_events
			Event.__pool.release(unloadEvent);
			#end
		}
	}

	/**
		Attempts to unload child SWF file contents and stops the execution of
		commands from loaded SWF files. This method attempts to unload SWF files
		that were loaded using `Loader.load()` or
		`Loader.loadBytes()` by removing references to EventDispatcher,
		NetConnection, Timer, Sound, or Video objects of the child SWF file. As a
		result, the following occurs for the child SWF file and the child SWF
		file's display list:

		* Sounds are stopped.
		* Stage event listeners are removed.
		* Event listeners for `enterFrame`,
		`frameConstructed`, `exitFrame`,
		`activate` and `deactivate` are removed.
		* Timers are stopped.
		* Camera and Microphone instances are detached
		* Movie clips are stopped.

		@param gc Provides a hint to the garbage collector to run on the child SWF
				  objects (`true`) or not (`false`). If you
				  are unloading many objects asynchronously, setting the
				  `gc` paramter to `false` might improve
				  application performance. However, if the parameter is set to
				  `false`, media and display objects of the child SWF
				  file might persist in memory after running the
				  `unloadAndStop()` command.
	**/
	public function unloadAndStop(gc:Bool = true):Void
	{
		if (content != null)
		{
			content.__stopAllMovieClips();
		}

		for (i in 0...__children.length)
		{
			__children[i].__stopAllMovieClips();
		}

		unload();

		if (gc)
		{
			#if cpp
			cpp.vm.Gc.run(false);
			#elseif neko
			neko.vm.Gc.run(false);
			#end
		}
	}

	@:noCompletion private function __addToRequestedParent(content:DisplayObject, parent:DisplayObjectContainer):Bool
	{
		try
		{
			parent.addChild(content);
			return true;
		}
		catch (error:Dynamic)
		{
			contentLoaderInfo.dispatchEvent(new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR, false, false,
				"Error #2195: Error thrown as Loader called addChild.", error));
			return false;
		}
	}

	@:noCompletion private function __closeLoad():Void
	{
		if (__loadCount == 0) return;

		__closeCount++;
		__loadCount = 0;

		contentLoaderInfo.__closeRequests();
		contentLoaderInfo.url = null;
		contentLoaderInfo.contentType = null;
	}

	// Whether a load that ends here was still in progress. `closeCount` is what it was when the load began.
	@:noCompletion private function __endLoad(closeCount:Int):Bool
	{
		if (closeCount != __closeCount) return false;

		__loadCount--;
		if (__loadCount == 0) contentLoaderInfo.__requests = null;
		return true;
	}

	@:noCompletion private function __getRequestedParent(context:LoaderContext):DisplayObjectContainer
	{
		var parent = context != null ? context.requestedContentParent : null;

		if ((parent is Loader))
		{
			throw new IllegalOperationError("Error #2194: Parameter LoaderContext.requestedContentParent cannot be a Loader.", 2194);
		}

		return parent;
	}

	// Makes way for new content, once nothing can be wrong with the call any more
	@:noCompletion private function __makeWay(parameters:Dynamic<String>):Void
	{
		__closeLoad();
		__bytesCount++;
		unload();
		contentLoaderInfo.parameters = parameters;
		contentLoaderInfo.bytesLoaded = 0;
		contentLoaderInfo.bytesTotal = 0;
	}

	// A copy, since later changes to the context do not count
	@:noCompletion private function __copyParameters(context:LoaderContext):Dynamic<String>
	{
		var source:Dynamic = context != null ? context.parameters : null;
		var result:Dynamic<String> = {};

		if ((source is Array))
		{
			var values:Array<Dynamic> = source;

			for (i in 0...values.length)
			{
				Reflect.setField(result, Std.string(i), values[i]);
			}
		}
		// The fields of any other object, such as a Date, are no parameters
		else if (Type.typeof(source) == TObject)
		{
			for (name in Reflect.fields(source))
			{
				Reflect.setField(result, name, Reflect.field(source, name));
			}
		}

		for (name in Reflect.fields(result))
		{
			if (!(Reflect.field(result, name) is String))
			{
				throw new IllegalOperationError("Error #2196: Parameter LoaderContext.parameters must be an Object with only String values.", 2196);
			}
		}

		return result;
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __dispatchError(error:Dynamic):Void
	{
		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (error, Event))
		{
			contentLoaderInfo.dispatchEvent(cast error);
		}
		else
		{
			contentLoaderInfo.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, Std.string(error)));
		}
	}

	// Event Handlers

	@:noCompletion private function Loader_onComplete(content:DisplayObject, parent:DisplayObjectContainer):Void
	{
		if (content == null)
		{
			__dispatchError("Unknown error");
			return;
		}

		this.content = content;
		// close() or unload() can have been called while this content was on its way
		__unloaded = false;
		contentLoaderInfo.content = content;
		content.__loaderInfo = contentLoaderInfo;

		if (contentLoaderInfo.width == -1 || contentLoaderInfo.height == -1)
		{
			contentLoaderInfo.width = Std.int(content.width);
			contentLoaderInfo.height = Std.int(content.height);
		}

		if (parent == null || !__addToRequestedParent(content, parent))
		{
			__addChildAt(content, 0);
		}

		contentLoaderInfo.dispatchEvent(new Event(Event.INIT));

		// A listener can have unloaded the content, or loaded something else
		if (this.content != content) return;

		#if openfl_pool_events
		var completeEvent = Event.__pool.get();
		completeEvent.type = Event.COMPLETE;
		#else
		var completeEvent = new Event(Event.COMPLETE);
		#end

		contentLoaderInfo.dispatchEvent(completeEvent);

		#if openfl_pool_events
		Event.__pool.release(completeEvent);
		#end
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function Loader_onError(error:Dynamic):Void
	{
		__dispatchError(error);
	}

	@:noCompletion private function Loader_onProgress(bytesLoaded:Int, bytesTotal:Int):Void
	{
		contentLoaderInfo.bytesLoaded = bytesLoaded;
		contentLoaderInfo.bytesTotal = bytesTotal;

		#if openfl_pool_events
		var progressEvent = ProgressEvent.__pool.get();
		progressEvent.type = ProgressEvent.PROGRESS;
		progressEvent.bytesLoaded = bytesLoaded;
		progressEvent.bytesTotal = bytesTotal;
		#else
		var progressEvent = new ProgressEvent(ProgressEvent.PROGRESS, false, false, bytesLoaded, bytesTotal);
		#end

		contentLoaderInfo.dispatchEvent(progressEvent);

		#if openfl_pool_events
		ProgressEvent.__pool.release(progressEvent);
		#end
	}
}
#else
typedef Loader = flash.display.Loader;
#end
