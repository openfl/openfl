package openfl.errors;

#if !flash
import haxe.CallStack;
import openfl.utils._internal.ErrorMessages;

/**
	The Error class contains information about an error that occurred in a script. In
	developing OpenFL applications, when you run your compiled code in a
	debugger, a message displays exceptions of type Error,
	or of a subclass, to help you troubleshoot the code. You create an Error object by
	using the Error constructor function. Typically, you throw a new Error object from
	within a `try` code block that is caught by a `catch` code block.

	You can also create a subclass of the Error class and throw instances of that subclass.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Error #if (haxe_ver >= "4.1.0") extends haxe.Exception #elseif (openfl_dynamic && haxe_ver < "4.0.0") implements Dynamic #end
{
	@:noCompletion private static inline var DEFAULT_TO_STRING:String = "Error";

	/**
		The length of the Error class, which is a function to ActionScript. As in the
		Flash runtimes, it is always 1.
	**/
	public static inline var length:Int = 1;

	/**
		Contains the reference number associated with the specific error message. For a
		custom Error object, this number is the value from the id parameter supplied in the
		constructor.
	**/
	public var errorID(default, null):Int;

	/**
		Contains the message associated with the Error object. By default, the value of
		this property is "Error". You can specify a message property when you create an
		Error object by passing the error string to the Error constructor function.
	**/
	#if (haxe_ver < "4.1.0")
	public var message:String;
	#end

	/**
		Contains the name of the Error object. By default, the value of this property is
		"Error".
	**/
	public var name:String;

	/**
		Creates a new Error object. If message is specified, its value is assigned to the
		object's Error.message property.

		@param	message	A string associated with the Error object; this parameter is optional.
		@param	id	A reference number to associate with the specific error message.
	**/
	public function new(message:String = "", id:Int = 0)
	{
		#if (haxe_ver >= "4.1.0")
		super(message);
		#else
		this.message = message;
		#end

		this.errorID = id;
		name = "Error";
	}

	/**
		Returns the text that the Flash runtimes have for an error number, such as
		"Error #1009: Cannot access a property or method of a null object reference."
		The places of what a certain error is about are `%1`, `%2` and so on.

		OpenFL has the texts of the errors that it throws itself. For another number it
		is the number alone, as in "Error #9999", which is what the Flash runtimes give
		for every number when no debugger is there.

		@param	index	The number of the error.
		@return	The text of the error.
	**/
	public static function getErrorMessage(index:Int):String
	{
		var text = ErrorMessages.get(index);
		return "Error #" + index + (text != null ? ": " + text : "");
	}

	/**
		Returns the call stack for an error at the time of the error's construction as a
		string. As shown in the following example, the first line of the return value is
		the string representation of the exception object, followed by the stack trace
		elements:

		```
		TypeError: Error #1009: Cannot access a property or method of a null object reference
			at com.xyz::OrderEntry/retrieveData()[/src/com/xyz/OrderEntry.as:995]
			at com.xyz::OrderEntry/init()[/src/com/xyz/OrderEntry.as:200]
			at com.xyz::OrderEntry()[/src/com/xyz/OrderEntry.as:148]
		```

		The preceding listing shows the value of this method when called in a debugger
		version of Flash Player or code running in the AIR Debug Launcher (ADL). When code
		runs in a release version of Flash Player or AIR, the stack trace is provided
		without the file path and line number information, as in the following example:

		```
		TypeError: Error #1009: Cannot access a property or method of a null object reference
			at com.xyz::OrderEntry/retrieveData()
			at com.xyz::OrderEntry/init()
			at com.xyz::OrderEntry()
		```

		For Flash Player 11.4 and earlier and AIR 3.4 and earlier, stack traces are only
		available when code is running in the debugger version of Flash Player or the AIR
		Debug Launcher (ADL). In non-debugger versions of those runtimes, calling this
		method returns `null`.

		@returns	A string representation of the call stack.
	**/
	public function getStackTrace():String
	{
		// as in Flash, the error itself first, then the stack, which a release build may not have
		return toString() + CallStack.toString(CallStack.exceptionStack());
	}

	/**
		Throws an error of the given class, with the text that `getErrorMessage()` has for
		the number.

		@param	type	The class of the error, whose constructor takes a message and a number.
		@param	index	The number of the error.
		@param	args	What is put in the places `%1`, `%2` and so on of the text. The place
						of one that is missing is left empty.
		@throws	TypeError The class is `null` (#1007).
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	#if (haxe_ver >= 4.2)
	public static function throwError(type:Class<Dynamic>, index:UInt, ...args:Dynamic):Dynamic
	{
	#else
	public static function throwError(type:Class<Dynamic>, index:UInt, ?p1:Dynamic, ?p2:Dynamic, ?p3:Dynamic, ?p4:Dynamic, ?p5:Dynamic):Dynamic
	{
		var args:Array<Dynamic> = [for (value in [p1, p2, p3, p4, p5]) value != null ? value : ""];
	#end
		if (type == null) throw new TypeError(getErrorMessage(1007), 1007);

		var message = ~/%([1-9])/g.map(getErrorMessage(index), function(place)
		{
			var i = Std.parseInt(place.matched(1)) - 1;
			return i < args.length ? Std.string(args[i]) : "";
		});

		throw Type.createInstance(type, [message, index]);
	}

	/**
		Returns the error's name, "Error" by default, followed by its message if it has one,
		as in "Error: message".

		@returns	The error's name and message.
	**/
	public #if (haxe_ver >= "4.1.0") override #end function toString():String
	{
		var text = name != null ? name : DEFAULT_TO_STRING;
		return message != null && message != "" ? text + ": " + message : text;
	}
}
#else
typedef Error = flash.errors.Error;
#end
