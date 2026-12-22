package openfl.globalization._internal;

#if !flash
import openfl.Vector;

/**
	Picks from the locales an application has those that suit a user, for
	`LocaleID.determinePreferredLocales()`.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class PreferredLocales
{
	/**
		With this keyword a language alone is as good as a region that is
		wanted alone, and a locale of another region is worth less.
	**/
	public static inline var USER_INTERFACE:String = "userinterface";

	/**
		Lists the locales of `have` whose language and script are wanted, the
		best first.
	**/
	public static function determine(want:Vector<String>, have:Vector<String>, keyword:String):Vector<String>
	{
		var preferred = new Vector<String>();
		var wanted = __read(want);
		var rest = __read(have);
		var first = 0;
		while (first < wanted.length)
		{
			// entries in a row that want the same language and script share what
			// there is of it: the best of the later ones come before what suits the
			// earlier ones less
			var last = first;
			while (last < wanted.length && wanted[last].isSameLanguage(wanted[first]))
			{
				last++;
			}
			for (step in 0...3)
			{
				for (i in first...last)
				{
					var suitable = [for (locale in rest) if (locale.isSameLanguage(wanted[i]) && locale.grade(wanted[i], keyword) <= step) locale];
					suitable.sort(Candidate.compare);
					for (locale in suitable)
					{
						preferred.push(locale.text);
						rest.remove(locale);
					}
				}
			}
			first = last;
		}
		return preferred;
	}

	private static function __read(texts:Vector<String>):Array<Candidate>
	{
		var candidates:Array<Candidate> = [];
		for (text in texts)
		{
			if (text != null) candidates.push(new Candidate(text, candidates.length));
		}
		return candidates;
	}
}

private class Candidate
{
	public var text(default, null):String;

	private var __grades:Array<Int>;
	private var __index:Int;
	private var __language:String;
	private var __name:LocaleName;
	private var __region:String;
	private var __script:String;

	public function new(text:String, index:Int)
	{
		this.text = text;
		__index = index;
		__name = new LocaleName(text);
		__language = __name.language;
		__script = __name.script != "" ? __name.script : LocaleData.getLikelyScript(__language, __name.region);
		__region = __name.region != "" ? __name.region : LocaleData.getLikelyRegion(__language, __name.script);
	}

	public function isSameLanguage(other:Candidate):Bool
	{
		return __language == other.__language && __script == other.__script;
	}

	/**
		Notes how well this locale suits a wanted one, for `compare()`, and
		gives the step it is taken in.
	**/
	public function grade(want:Candidate, keyword:String):Int
	{
		var isInterface = keyword == PreferredLocales.USER_INTERFACE;
		var isImplied = __name.region == "";
		var isLikely = __region == LocaleData.getLikelyRegion(__language);
		var region;
		if (__region == want.__region)
		{
			region = isImplied == (isInterface && want.__name.region == "") ? 0 : 1;
		}
		else if (isInterface)
		{
			region = isImplied ? 3 : 2;
		}
		else
		{
			region = isImplied ? 4 : isLikely ? 2 : 3;
		}

		var isOtherVariant = __name.variant != want.__name.variant;
		var value = want.__name.get(keyword);
		var isKeywordMet = value != null && value == __name.get(keyword);
		var met = 0;
		for (key in want.__name.keys)
		{
			if (want.__name.get(key) == __name.get(key)) met++;
		}
		__grades = [region, isOtherVariant ? 1 : 0, -met, __name.keys.length - met, isKeywordMet ? 0 : 1, __index];

		if (region >= 2 || (isInterface && region == 1 && isOtherVariant)) return 2;
		return !isInterface && region == 0 && isKeywordMet && isLikely ? 0 : 1;
	}

	public static function compare(a:Candidate, b:Candidate):Int
	{
		for (i in 0...a.__grades.length)
		{
			if (a.__grades[i] != b.__grades[i]) return a.__grades[i] - b.__grades[i];
		}
		return 0;
	}
}
#end
