package openfl.system;

#if !flash
#if lime
import lime.system.Clipboard;
import lime.system.System as LimeSystem;
#end
#if neko
import neko.vm.Gc;
#elseif cpp
import cpp.vm.Gc;
#elseif hl
import hl.Gc;
#end

/**
	The System class contains properties related to local settings and
	operations. Among these are settings for camers and microphones, operations
	with shared objects and the use of the Clipboard.

	Additional properties and methods are in other classes within the
	openfl.system package: the Capabilities class, the IME class, and the
	Security class.

	This class contains only static methods and properties. You cannot
	create new instances of the System class.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.system.IME)
@:final class System
{
	/**
		The amount of memory (in bytes) that is allocated to the application
		and that is not in use. This unused portion of allocated memory
		(`System.totalMemory`) fluctuates as garbage collection takes place.
		Use this property to monitor garbage collection.

		In OpenFL, this is the memory reserved by the Haxe garbage collector
		that is not in use. On HTML5, this uses `performance.memory` where the
		browser supports it, and is `0` otherwise. On HashLink, this is `0`.
	**/
	public static var freeMemory(get, never):Float;

	/**
		The currently installed system IME. To register for `imeComposition`
		events, call `addEventListener()` on this instance.

		@see `openfl.system.IME`
	**/
	public static var ime(get, never):IME;

	/**
		The entire amount of memory (in bytes) used by an application. In
		Adobe AIR, this is the amount of resident private memory for the
		entire process.

		In OpenFL, this is the total memory reserved by the Haxe garbage
		collector (or the JavaScript heap on HTML5, where the browser supports
		`performance.memory`). It does not include memory allocated outside the
		garbage collector, such as native libraries and GPU resources, so it is
		lower than the memory used by the whole process.
	**/
	public static var privateMemory(get, never):Float;

	/**
		This is 0, as it is in AIR.
	**/
	@:noCompletion @:dox(hide) public static var processCPUUsage(get, never):Float;

	/**
		The amount of memory (in bytes) currently in use that has been directly
		allocated by Flash Player or AIR.

		This property does not return _all_ memory used by an OpenFL
		application or by the application (such as a browser) containing Flash
		Player content. The browser or operating system may consume other memory.
		The `System.privateMemory` property reflects _all_ memory
		used by an application.

		If the amount of memory allocated is greater than the maximum value for
		a uint object(`uint.MAX_VALUE`, or 4,294,967,295), then this
		property is set to 0. The `System.totalMemoryNumber` property
		allows larger values.
	**/
	public static var totalMemory(get, never):Int;

	/**
		The amount of memory (in bytes) currently in use that has been directly
		allocated by Flash Player or AIR.

		This property is expressed as a Float, which allows higher values than the
		`System.totalMemory` property, which is of type Int.

		This property does not return _all_ memory used by an OpenFL
		application or by the application (such as a browser) containing Flash
		Player content. The browser or operating system may consume other memory.
		The `System.privateMemory` property reflects _all_ memory
		used by an application.
	**/
	public static var totalMemoryNumber(get, never):Float;

	/**
		A Boolean value that determines which code page to use to interpret
		external text files. When the property is set to `false`,
		external text files are interpretted as Unicode. (These files must be
		encoded as Unicode when you save them.) When the property is set to
		`true`, external text files are interpretted using the
		traditional code page of the operating system running the application. The
		default value of `useCodePage` is `false`.

		Text that you load as an external file (using
		`Loader.load()`, the URLLoader class or URLStream) must have
		been saved as Unicode in order for the application to recognize it as
		Unicode. To encode external files as Unicode, save the files in an
		application that supports Unicode, such as Notepad on Windows.

		If you load external text files that are not Unicode-encoded, set
		`useCodePage` to `true`. Add the following as the
		first line of code of the file that is loading the data (for Flash
		Professional, add it to the first frame):
		`System.useCodePage = true;`

		When this code is present, the application interprets external text
		using the traditional code page of the operating system. For example, this
		is generally CP1252 for an English Windows operating system and Shift-JIS
		for a Japanese operating system.

		If you set `useCodePage` to `true`, Flash Player
		6 and later treat text as Flash Player 5 does.(Flash Player 5 treated all
		text as if it were in the traditional code page of the operating system
		running the player.)

		If you set `useCodePage` to `true`, remember that
		the traditional code page of the operating system running the application
		must include the characters used in your external text file in order to
		display your text. For example, if you load an external text file that
		contains Chinese characters, those characters cannot display on a system
		that uses the CP1252 code page because that code page does not include
		Chinese characters.

		To ensure that users on all platforms can view external text files used
		in your application, you should encode all external text files as Unicode
		and leave `useCodePage` set to `false`. This way,
		the application (Flash Player 6 and later, or AIR) interprets the text as
		Unicode.
	**/
	public static var useCodePage:Bool = false;

	/**
		Undocumented property
	**/
	@:noCompletion @:dox(hide) public static var vmVersion(get, never):String;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(System, {
			"freeMemory": {
				get: function()
				{
					return System.get_freeMemory();
				}
			},
			"ime": {
				get: function()
				{
					return System.get_ime();
				}
			},
			"privateMemory": {
				get: function()
				{
					return System.get_privateMemory();
				}
			},
			"processCPUUsage": {
				get: function()
				{
					return System.get_processCPUUsage();
				}
			},
			"totalMemory": {
				get: function()
				{
					return System.get_totalMemory();
				}
			},
			"totalMemoryNumber": {
				get: function()
				{
					return System.get_totalMemoryNumber();
				}
			},
			"vmVersion": {
				get: function()
				{
					return System.get_vmVersion();
				}
			},
		});
	}
	#end

	/**
		Makes the specified XML object immediately available for garbage
		collection. This method will remove parent and child connections
		between all the nodes for the specified XML node.

		@param node XML reference that should be made available for garbage
					collection.
	**/
	@:noCompletion @:dox(hide) public static function disposeXML(node:Dynamic):Void {}

	/**
		Closes Flash Player.

		_For the standalone Flash Player debugger version only._

		OpenFL applications on desktop operating systems should call the
		`NativeApplication.exit()` method to exit the application. It is not
		recommended to manually exit an application on mobile operating systems.

		@param code A value to pass to the operating system. Typically, if the
					process exits normally, the value is 0.
	**/
	public static function exit(code:Int):Void
	{
		#if lime
		LimeSystem.exit(code);
		#end
	}

	/**
		Forces the garbage collection process.

		_OpenFL target support:_ This feature is supported on all desktop
		operating systems, on iOS, and on Android. This feature is not supported
		on the html5 target.

		For Adobe Flash Player, the `System.gc()` method is only enabled in
		the debugger version of the runtime.

		In an AIR application, the `System.gc()` method is only enabled
		in content running in the AIR Debug Launcher (ADL) or, in an installed
		application, in content in the application security sandbox.
	**/
	public static function gc():Void
	{
		#if (cpp || neko)
		return Gc.run(true);
		#elseif hl
		return Gc.major();
		#end
	}

	#if !openfl_strict
	/**
		Pauses Flash Player or the AIR Debug Launcher (ADL). After calling this
		method, nothing in the application continues except the delivery of Socket
		events.

		_For the Flash Player debugger version or the AIR Debug Launcher
		(ADL) only._

	**/
	public static function pause():Void
	{
		openfl.utils._internal.Lib.notImplemented();
	}
	#end

	/**
		Advise the garbage collector that if the collector's imminence exceeds
		the function's imminence parameter then the collector should finish the
		incremental collection cycle.

		The Flash Runtime garbage collector algorithm runs incrementally while
		marking memory in use. It pauses application execution when collecting
		unused portions of memory. The pause that occurs as the incremental
		collection cycle finishes can be longer than desired and can be
		observable or audible in some programs. This function allows the
		application to advise the runtime that it is a good time to both
		complete the marking and perform collection. Scheduling potential pauses
		for times when the user won't notice them makes for a better user
		experience. For example, a game might call this function upon the
		completion of a level in a game, thus reducing the chances of a pause
		occurring during gameplay.

		Imminence is defined as how far through marking the collector believes
		it is, and therefore how close it is to triggering a collection pause.
		The imminence argument to this function is a threshold: the garbage
		collector will be invoked only if the actual imminence exceeds the
		threshold value. Otherwise, this call returns immediately without taking
		action.

		By calling this function with a low imminence value, the application
		indicates that it is willing to accept that a relatively large amount of
		marking must be completed. A high imminence value, on the other hand,
		indicates that the application should be paused only if marking is
		nearly complete.  Typically, pauses are longer in the former case than
		in the latter.

		The amount of memory being freed does not depend on the imminence
		parameter. It only depends on the number of freeable objects. If the
		application has recently released references to large data structures
		or to a large number of objects, a low imminence parameter will tend to
		trigger a collection that will free those objects immediately.

		_OpenFL target support:_ This feature is supported on all desktop
		operating systems, on iOS, and on Android. This feature is not supported
		on the html5 target. Since most Haxe targets provide very little control
		over the behavior of their garbage collectors, this method is more
		limited in OpenFL, compared to Adobe AIR. In OpenFL, the imminence
		parameter will always trigger garbage collection if its value is less
		than `0.25`. If the imminence parameter's value is equal to greater than
		`0.25`, garbage collection will not be triggered.

		@param imminence A number between 0 and 1, where 0 means less imminent
		and 1 means most imminent. Values less than 0 default to 0.25. Values
		greater than 1.0 default to 1.0. NaN defaults to 0.75
	**/
	public static function pauseForGCIfCollectionImminent(imminence:Float = 0.75):Void
	{
		if (Math.isNaN(imminence))
		{
			imminence = 0.75;
		}
		else if (imminence > 1.0)
		{
			imminence = 1.0;
		}
		else if (imminence < 0.0)
		{
			imminence = 0.25;
		}
		if (imminence < 0.25)
		{
			System.gc();
		}
	}

	#if !openfl_strict
	/**
		Resumes the application after calling `System.pause()`.

		_For the Flash Player debugger version or the AIR Debug Launcher
		(ADL) only._

	**/
	public static function resume():Void
	{
		openfl.utils._internal.Lib.notImplemented();
	}
	#end

	/**
		Replaces the contents of the Clipboard with a specified text string. This
		method works from any security context when called as a result of a user
		event (such as a keyboard or input device event handler).

		This method is provided for SWF content running in Flash Player 9. It
		allows only adding String content to the Clipboard.

		Flash Player 10 content, content in the application security sandbox
		in an AIR application, and Haxe "sys" targets can call the
		`Clipboard.setData()` method.

		@param string A plain-text string of characters to put on the system
					  Clipboard, replacing its current contents (if any).
	**/
	public static function setClipboard(string:String):Void
	{
		#if lime
		Clipboard.text = string;
		#end
	}

	// Getters & Setters
	@:noCompletion private static function get_ime():IME
	{
		if (IME.__instance == null) IME.__instance = new IME();
		return IME.__instance;
	}

	@:noCompletion private static function get_freeMemory():Float
	{
		#if neko
		return Gc.stats().free;
		#elseif cpp
		var free = Gc.memInfo64(Gc.MEM_INFO_RESERVED) - Gc.memInfo64(Gc.MEM_INFO_USAGE);
		return free > 0 ? free : 0;
		#elseif (js && html5)
		return
			untyped #if haxe4 js.Syntax.code #else __js__ #end ("(window.performance && window.performance.memory) ? window.performance.memory.totalJSHeapSize - window.performance.memory.usedJSHeapSize : 0");
		#else
		return 0;
		#end
	}

	@:noCompletion private static function get_privateMemory():Float
	{
		#if neko
		return Gc.stats().heap;
		#elseif cpp
		return Gc.memInfo64(Gc.MEM_INFO_RESERVED);
		#elseif (js && html5)
		return
			untyped #if haxe4 js.Syntax.code #else __js__ #end ("(window.performance && window.performance.memory) ? window.performance.memory.totalJSHeapSize : 0");
		#elseif hl
		return Gc.stats().currentMemory;
		#else
		return 0;
		#end
	}

	@:noCompletion private static function get_processCPUUsage():Float
	{
		return 0;
	}

	@:noCompletion private static function get_totalMemory():Int
	{
		#if neko
		return Gc.stats().heap;
		#elseif cpp
		return untyped __global__.__hxcpp_gc_used_bytes();
		#elseif (js && html5)
		return
			untyped #if haxe4 js.Syntax.code #else __js__ #end ("(window.performance && window.performance.memory) ? window.performance.memory.usedJSHeapSize : 0");
		#elseif hl
		return Std.int(Gc.stats().currentMemory);
		#else
		return 0;
		#end
	}

	@:noCompletion private static function get_totalMemoryNumber():Float
	{
		#if cpp
		return Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE);
		#elseif hl
		return Gc.stats().currentMemory;
		#else
		return System.totalMemory;
		#end
	}

	@:noCompletion private static function get_vmVersion():String
	{
		return "1.0.0";
	}
}
#else
typedef System = flash.system.System;
#end
