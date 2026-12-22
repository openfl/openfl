package;

import openfl.desktop.ClipboardFormats;
import utest.Assert;
import utest.Test;

class ClipboardFormatsTest extends Test
{
	public function spec()
	{
		switch (ClipboardFormats.HTML_FORMAT)
		{
			case ClipboardFormats.HTML_FORMAT, ClipboardFormats.RICH_TEXT_FORMAT, ClipboardFormats.TEXT_FORMAT:
				Assert.isTrue(true);
			#if (!flash || air)
			case ClipboardFormats.BITMAP_FORMAT, ClipboardFormats.FILE_LIST_FORMAT, ClipboardFormats.FILE_PROMISE_LIST_FORMAT, ClipboardFormats.URL_FORMAT:
				Assert.isTrue(true);
			#end
		}
	}

	#if (!flash || air)
	// The names AIR gives the formats
	public function test_names()
	{
		Assert.equals("air:bitmap", ClipboardFormats.BITMAP_FORMAT);
		Assert.equals("air:file list", ClipboardFormats.FILE_LIST_FORMAT);
		Assert.equals("air:file promise list", ClipboardFormats.FILE_PROMISE_LIST_FORMAT);
		Assert.equals("air:html", ClipboardFormats.HTML_FORMAT);
		Assert.equals("air:rtf", ClipboardFormats.RICH_TEXT_FORMAT);
		Assert.equals("air:text", ClipboardFormats.TEXT_FORMAT);
		Assert.equals("air:url", ClipboardFormats.URL_FORMAT);
	}
	#end
}
