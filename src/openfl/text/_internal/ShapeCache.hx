package openfl.text._internal;

#if !flash
import haxe.ds.IntMap;
import haxe.ds.StringMap;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.TextFormat)
@SuppressWarnings("checkstyle:FieldDocComment")
class ShapeCache
{
	// How many words are kept, apart from those of the text that was laid out last
	private static inline var LIMIT:Int = 256;

	private var __count:Int = 0;
	private var __previous:ShapeCache;
	private var __shortWordMap:StringMap<StringMap< #if (html5 && js) Array<Float> #else Array<GlyphPosition> #end>>;
	private var __longWordMap:StringMap<IntMap<CacheMeasurement>>;

	public function new()
	{
		__shortWordMap = new StringMap();
		__longWordMap = new StringMap();
	}

	private static function hashFunction(key:String):Int
	{
		var hash = 0, i, chr;
		for (i in 0...key.length)
		{
			chr = key.charCodeAt(i);
			hash = ((hash << 5) - hash) + chr;
			hash |= 0;
		}
		return hash;
	}

	/**
		To be called before a text is laid out. Once there are many words, those that neither the last text nor the
		coming one uses are dropped, or a field whose text keeps changing, such as a clock, would keep every word it
		has ever shown.
	**/
	public function trim():Void
	{
		if (__count <= LIMIT) return;

		// cache() takes back what is still used
		__previous = new ShapeCache();
		__previous.__shortWordMap = __shortWordMap;
		__previous.__longWordMap = __longWordMap;
		__shortWordMap = new StringMap();
		__longWordMap = new StringMap();
		__count = 0;
	}

	public function cache(formatRange:TextFormatRange,
			getPositions:#if (js && html5) Void->Array<Float>,
		wordKey:String = null #else TextLayout #end):#if (js && html5) Array<Float> #else Array<GlyphPosition> #end
	{
		var formatKey:String = formatRange.format.__cacheKey;
		if (formatKey == null)
		{
			formatKey = formatRange.format.__toCacheKey();
		}
		#if (!(js && html5))
		var wordKey:String = getPositions.text;
		#end

		var positions = __get(wordKey, formatKey);

		if (positions == null)
		{
			if (__previous != null) positions = __previous.__get(wordKey, formatKey);
			if (positions == null) positions = #if (js && html5) getPositions() #else getPositions.positions #end;

			__set(wordKey, formatKey, positions);
			__count++;
		}

		return positions;
	}

	private function __get(wordKey:String, formatKey:String):#if (js && html5) Array<Float> #else Array<GlyphPosition> #end
	{
		if (wordKey.length > 15)
		{
			var formatMap = __longWordMap.get(formatKey);
			var measurement = formatMap != null ? formatMap.get(hashFunction(wordKey)) : null;
			return (measurement != null && measurement.exists(wordKey)) ? measurement.get(wordKey) : null;
		}

		var formatMap = __shortWordMap.get(formatKey);
		return formatMap != null ? formatMap.get(wordKey) : null;
	}

	private function __set(wordKey:String, formatKey:String, positions:#if (js && html5) Array<Float> #else Array<GlyphPosition> #end):Void
	{
		if (wordKey.length > 15)
		{
			var formatMap = __longWordMap.get(formatKey);
			if (formatMap == null)
			{
				formatMap = new IntMap();
				__longWordMap.set(formatKey, formatMap);
			}

			var hash = hashFunction(wordKey);
			var measurement = formatMap.get(hash);
			if (measurement == null)
			{
				formatMap.set(hash, new CacheMeasurement(wordKey, positions));
			}
			else
			{
				measurement.set(wordKey, positions);
			}
		}
		else
		{
			var formatMap = __shortWordMap.get(formatKey);
			if (formatMap == null)
			{
				formatMap = new StringMap();
				__shortWordMap.set(formatKey, formatMap);
			}

			formatMap.set(wordKey, positions);
		}
	}
}
#end
