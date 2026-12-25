package;

#if !flash
#if !(js && html5)
import openfl.text._internal.GlyphPosition;
#end
import openfl.text._internal.ShapeCache;
import openfl.text._internal.TextFormatRange;
#if !(js && html5)
import openfl.text._internal.TextLayout;
#end
import openfl.text.TextField;
import openfl.text.TextFormat;
import utest.Assert;
import utest.Test;

@:access(openfl.text._internal.ShapeCache)
@:access(openfl.text._internal.TextEngine)
@:access(openfl.text.TextField)
class ShapeCacheTest extends Test
{
	private var cache:ShapeCache;
	private var range:TextFormatRange;

	private function setup():Void
	{
		cache = new ShapeCache();
		range = new TextFormatRange(new TextFormat("_sans", 12), 0, 1);
	}

	// Each measurement gives another array, so that the same one means that it was kept
	private function measure(word:String):Array< #if (js && html5) Float #else GlyphPosition #end>
	{
		#if (js && html5)
		return cache.cache(range, function() return [], word);
		#else
		var layout = new TextLayout();
		layout.text = word;
		return cache.cache(range, layout);
		#end
	}

	private function countWords(cache:ShapeCache):Int
	{
		var count = 0;
		if (cache == null) return count;
		for (words in cache.__shortWordMap)
		{
			for (word in words)
				count++;
		}
		for (words in cache.__longWordMap)
		{
			for (word in words)
				count++;
		}
		return count;
	}

	public function test_cache()
	{
		var short = measure("word");
		var long = measure("a word of many letters");
		Assert.isTrue(short == measure("word"));
		Assert.isTrue(long == measure("a word of many letters"));
		Assert.isFalse(short == measure("other"));
		Assert.isFalse(long == measure("another word of many letters"));

		range = new TextFormatRange(new TextFormat("_sans", 13), 0, 1);
		Assert.isFalse(short == measure("word"));
		Assert.isFalse(long == measure("a word of many letters"));
	}

	public function test_cache_sameHash()
	{
		var rest = "BBBBBBBBBBBBBBBB";
		Assert.equals(ShapeCache.hashFunction("Aa" + rest), ShapeCache.hashFunction("BB" + rest));

		var first = measure("Aa" + rest);
		var second = measure("BB" + rest);
		Assert.isFalse(first == second);
		Assert.isTrue(first == measure("Aa" + rest));
		Assert.isTrue(second == measure("BB" + rest));
	}

	public function test_trim()
	{
		var used = measure("used");
		var usedLong = measure("used, and of many letters");
		var dropped = measure("dropped");

		cache.trim();
		Assert.isTrue(dropped == measure("dropped"));

		for (i in 0...1000)
		{
			measure("a" + i);
		}

		cache.trim();
		Assert.isTrue(used == measure("used"));
		Assert.isTrue(usedLong == measure("used, and of many letters"));

		for (i in 0...1000)
		{
			measure("b" + i);
		}

		cache.trim();
		Assert.isTrue(used == measure("used"));
		Assert.isTrue(usedLong == measure("used, and of many letters"));
		Assert.isFalse(dropped == measure("dropped"));
	}

	#if !openfl_disable_text_measurement_cache
	public function test_changingText()
	{
		var textField = new TextField();
		textField.width = 1000;

		for (i in 0...3000)
		{
			textField.text = "Score " + i;
			textField.textWidth;
		}

		var cache = textField.__textEngine.__shapeCache;
		var count = countWords(cache) + countWords(cache.__previous);
		Assert.isTrue(count > 0 && count < 1000, 'the field keeps $count words');
	}
	#end
}
#end
