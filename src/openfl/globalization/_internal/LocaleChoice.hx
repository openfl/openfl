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

	private var __hasData:String->Bool;

	/**
		Finds the locale. If a class has less data than there are locales,
		`hasData` tells which ones it can use.
	**/
	public function new(requestedLocaleIDName:String, hasData:String->Bool = null)
	{
		__hasData = hasData;
		checkNonNull(requestedLocaleIDName, "requestedLocaleIDName");
		var name = new LocaleName(requestedLocaleIDName);
		requestedName = name.name;
		status = NO_ERROR;
		if (requestedName == "" || requestedName == LocaleID.DEFAULT)
		{
			__chooseDefault();
			return;
		}
		actualName = __find(name);
		if (actualName == null && name.region != "")
		{
			// the language as it is spoken elsewhere
			status = USING_FALLBACK_WARNING;
			actualName = __find(name.withoutRegion());
		}
		if (actualName == null)
		{
			__chooseDefault();
			status = USING_DEFAULT_WARNING;
		}
	}

	private function __find(name:LocaleName):String
	{
		var found = LocaleData.find(name);
		return found == null || __hasData == null || __hasData(found) ? found : null;
	}

	private function __chooseDefault():Void
	{
		actualName = LocaleData.getDefaultName();
		if (__hasData == null || __hasData(actualName)) return;
		status = USING_FALLBACK_WARNING;
		actualName = LocaleData.FALLBACK;
	}

	public static function checkNonNull(value:Dynamic, parameter:String):Void
	{
		if (value == null) throw new TypeError("Error #2007: Parameter " + parameter + " must be non-null.", 2007);
	}
}
#end
