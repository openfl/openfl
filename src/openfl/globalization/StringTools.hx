package openfl.globalization;

#if !flash
import openfl.globalization._internal.CaseMap;
import openfl.globalization._internal.LocaleChoice;
import openfl.globalization._internal.LocaleData;
import openfl.Vector;

/**
	The StringTools class changes the case of strings by the rules of a locale's
	language. In Turkish, for example, the upper case of "i" has a dot.

	A web browser has rules of its own. On other targets OpenFL has those of Adobe
	AIR on Windows, which change one character into one other. The browser's also
	know of ligatures and of the Greek letter sigma at the end of a word.

	Haxe has a class of the same name in no package. A file in need of both can
	import this one under another name:
	`import openfl.globalization.StringTools as LocaleStringTools;`

	@see `openfl.globalization.LocaleID`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class StringTools
{
	/**
		The name of the locale whose rules this object uses.

		It can be another one than `requestedLocaleIDName`. The user's default
		locale is used if the requested name is `LocaleID.DEFAULT`, and if there
		is no data for the requested locale. `lastOperationStatus` tells after
		the constructor which was the case.
	**/
	public var actualLocaleIDName(get, never):String;

	/**
		The status of the last operation of this object. The constructor and the
		methods change it, reading a property does not.
	**/
	public var lastOperationStatus(get, never):LastOperationStatus;

	/**
		The name of the locale given to the constructor, with its parts in
		their usual case.
	**/
	public var requestedLocaleIDName(get, never):String;

	@:noCompletion private var __lastOperationStatus:LastOperationStatus;
	@:noCompletion private var __locale:LocaleChoice;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(StringTools.prototype, {
			"actualLocaleIDName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_actualLocaleIDName (); }")
			},
			"lastOperationStatus": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_lastOperationStatus (); }")
			},
			"requestedLocaleIDName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_requestedLocaleIDName (); }")
			}
		});
	}
	#end

	/**
		Creates an object for the strings of a locale.

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR` if there is
		data for the locale, `LastOperationStatus.USING_FALLBACK_WARNING` if
		there is data only for the language in another region, and
		`LastOperationStatus.USING_DEFAULT_WARNING` if there is none and the
		user's default locale is used instead.

		@param	requestedLocaleIDName	The name of a locale, such as "en-US",
										or `LocaleID.DEFAULT` for the user's
										own.
		@throws TypeError If the name is `null`.
	**/
	public function new(requestedLocaleIDName:String)
	{
		__locale = new LocaleChoice(requestedLocaleIDName);
		__lastOperationStatus = __locale.status;
	}

	/**
		Lists the names of the locales this class has data for.
	**/
	public static function getAvailableLocaleIDNames():Vector<String>
	{
		return new Vector<String>(LocaleData.getNames());
	}

	/**
		Changes a string to lower case. `lastOperationStatus` becomes
		`LastOperationStatus.NO_ERROR`.

		@param	s	The string to change.
		@return	The string in lower case.
		@throws TypeError If the string is `null`.
	**/
	public function toLowerCase(s:String):String
	{
		LocaleChoice.checkNonNull(s, "s");
		__lastOperationStatus = NO_ERROR;
		#if (js && html5)
		return untyped s.toLocaleLowerCase(__locale.actualName);
		#else
		return CaseMap.toLowerCase(s, CaseMap.hasDottedPairs(__locale.actualName));
		#end
	}

	/**
		Changes a string to upper case. It can become longer: the upper case of
		the sharp s is "SS". `lastOperationStatus` becomes
		`LastOperationStatus.NO_ERROR`.

		@param	s	The string to change.
		@return	The string in upper case.
		@throws TypeError If the string is `null`.
	**/
	public function toUpperCase(s:String):String
	{
		LocaleChoice.checkNonNull(s, "s");
		__lastOperationStatus = NO_ERROR;
		#if (js && html5)
		return untyped s.toLocaleUpperCase(__locale.actualName);
		#else
		return CaseMap.toUpperCase(s, CaseMap.hasDottedPairs(__locale.actualName));
		#end
	}

	// Get & Set Methods
	@:noCompletion private function get_actualLocaleIDName():String
	{
		return __locale.actualName;
	}

	@:noCompletion private function get_lastOperationStatus():LastOperationStatus
	{
		return __lastOperationStatus;
	}

	@:noCompletion private function get_requestedLocaleIDName():String
	{
		return __locale.requestedName;
	}
}
#else
typedef StringTools = flash.globalization.StringTools;
#end
