package openfl.globalization._internal;

#if !flash
import openfl.errors.TypeError;
import openfl.globalization.LastOperationStatus;

/**
	The locale that is used for the one asked for.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class LocaleChoice
{
	public var requestedName(default, null):String;
	public var actualName(default, null):String;
	public var status(default, null):LastOperationStatus;

	public function new(requestedLocaleIDName:String)
	{
		checkNonNull(requestedLocaleIDName, "requestedLocaleIDName");
		var name = new LocaleName(requestedLocaleIDName);
		requestedName = name.name;
		status = NO_ERROR;
		if (requestedName == "" || requestedName == LocaleID.DEFAULT)
		{
			actualName = LocaleData.getDefaultName();
			return;
		}
		actualName = LocaleData.find(name);
		if (actualName == null && name.region != "")
		{
			// the language as it is spoken elsewhere
			status = USING_FALLBACK_WARNING;
			actualName = LocaleData.find(name.withoutRegion());
		}
		if (actualName == null)
		{
			status = USING_DEFAULT_WARNING;
			actualName = LocaleData.getDefaultName();
		}
	}

	public static function checkNonNull(value:Dynamic, parameter:String):Void
	{
		if (value == null) throw new TypeError("Error #2007: Parameter " + parameter + " must be non-null.", 2007);
	}
}
#end
