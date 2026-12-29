package openfl.net;

#if !flash
import openfl.errors.TypeError;
import openfl.utils._internal.AS3Number;
import openfl.utils._internal.PercentEncoding;

/**
	The URLVariables class allows you to transfer variables between an
	application and a server. Use URLVariables objects with methods of the
	URLLoader class, with the `data` property of the URLRequest
	class, and with openfl.net package functions.

	@see [Loading external data](https://books.openfl.org/openfl-developers-guide/http-communications/loading-external-data.html)
	@see `openfl.net.URLRequest`
	@see `openfl.net.URLLoader`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:forward
abstract URLVariables(Dynamic) from Dynamic to Dynamic
{
	/**
		Creates a new URLVariables object. You pass URLVariables objects to the
		`data` property of URLRequest objects.

		If you call the URLVariables constructor with a string, the
		`decode()` method is automatically called to convert the string
		to properties of the URLVariables object.

		@param source A URL-encoded string containing name/value pairs.
	**/
	public function new(source:String = null)
	{
		this = {};

		if (source != null)
		{
			decode(source);
		}
	}

	/**
		Converts the variable string to properties of the specified URLVariables
		object. The variables that the object had before are deleted first, where
		Flash adds to them. A variable that the string has more than once gets an
		array of its values.

		This method is used internally by the URLVariables events. Most users
		do not need to call this method directly.

		@param source A URL-encoded query string containing name/value pairs.
		@throws Error The source parameter must be a URL-encoded query string
					  containing name/value pairs.
	**/
	public function decode(source:String):Void
	{
		#if !cpp
		if (source == null)
		{
			throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		}
		#end

		for (field in Reflect.fields(this))
		{
			Reflect.deleteField(this, field);
		}

		#if cpp
		// It has always been taken for no text there
		if (source == null) return;
		#end

		for (pair in source.split("&"))
		{
			var eq = pair.indexOf("=");
			var name = PercentEncoding.unescape(__plusToSpace(eq == -1 ? pair : pair.substr(0, eq)));
			var value = eq == -1 ? "" : PercentEncoding.unescape(__plusToSpace(pair.substr(eq + 1)));

			// A name that is there more than once has an array of its values
			var previous:Dynamic = Reflect.hasField(this, name) ? Reflect.field(this, name) : null;
			if (eq == -1 || previous == null)
			{
				Reflect.setField(this, name, value);
			}
			else if ((previous is Array))
			{
				(previous : Array<Dynamic>).push(value);
			}
			else
			{
				Reflect.setField(this, name, ([previous, value] : Array<Dynamic>));
			}
		}
	}

	/**
		Returns a string containing all enumerable variables, in the MIME content
		encoding _application/x-www-form-urlencoded_.

		@return A URL-encoded string containing name/value pairs.
	**/
	public function toString():String
	{
		var result = new Array<String>();

		for (field in Reflect.fields(this))
		{
			var name = __escape(field) + "=";
			var value:Dynamic = Reflect.field(this, field);
			if ((value is Array))
			{
				for (item in (value : Array<Dynamic>))
				{
					result.push(name + __escape(__valueToString(item)));
				}
			}
			else
			{
				result.push(name + __escape(__valueToString(value)));
			}
		}

		return result.join("&");
	}

	// A signature that a program has made from the text before must still match
	@:noCompletion private static inline function __escape(value:String):String
	{
		return PercentEncoding.escape(value, true);
	}

	@:noCompletion private static function __plusToSpace(value:String):String
	{
		return StringTools.replace(value, "+", " ");
	}

	@:noCompletion private static function __valueToString(value:Dynamic):String
	{
		if ((value is Float)) return AS3Number.toString(value);
		if ((value is Array)) return [for (item in (value : Array<Dynamic>)) item != null ? __valueToString(item) : ""].join(",");
		return Std.string(value);
	}

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:arrayAccess private inline function __get(key:String):Dynamic
	{
		return Reflect.field(this, key);
	}

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:arrayAccess private inline function __set(key:String, value:String):Void
	{
		Reflect.setField(this, key, value);
	}
}
#else
typedef URLVariables = flash.net.URLVariables;
#end
