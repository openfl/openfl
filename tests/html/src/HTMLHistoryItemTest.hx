package;

#if (!flash || air)
import openfl.html.HTMLHistoryItem;
#end
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class HTMLHistoryItemTest extends Test
{
	#if (!flash || air)
	public function test_new_()
	{
		var item = new HTMLHistoryItem("http://a/", "http://b/", true, "Title");

		Assert.equals("http://a/", item.url);
		Assert.equals("http://b/", item.originalUrl);
		Assert.isTrue(item.isPost);
		Assert.equals("Title", item.title);

		item = new HTMLHistoryItem(null, null, false, null);

		Assert.isNull(item.url);
		Assert.isNull(item.originalUrl);
		Assert.isFalse(item.isPost);
		Assert.isNull(item.title);
	}
	#end
}
