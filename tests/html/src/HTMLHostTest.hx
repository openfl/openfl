package;

#if (!flash || air)
import openfl.errors.TypeError;
import openfl.geom.Rectangle;
import openfl.html.HTMLHost;
import openfl.html.HTMLLoader;
import openfl.html.HTMLWindowCreateOptions;
#end
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives for an HTMLHost object without
	an HTMLLoader object.
**/
class HTMLHostTest extends Test
{
	#if (!flash || air)
	public function test_noLoader()
	{
		for (host in [new HTMLHost(), new HTMLHost(true), new HTMLHost(false)])
		{
			Assert.isNull(host.htmlLoader);
			Assert.isNull(host.windowRect);
			host.windowRect = new Rectangle(1, 2, 300, 400);
			Assert.isNull(host.windowRect);
			host.windowRect = null;

			host.updateLocation("about:blank");
			host.updateLocation(null);
			host.updateStatus("status");
			host.updateTitle("title");
			host.updateTitle(null);
			host.windowBlur();
			host.windowClose();
			host.windowFocus();
		}
	}

	public function test_createWindow()
	{
		// with the profile of a desktop, AIR opens one
		if (!HTMLLoader.isSupported)
		{
			Assert.isNull(new HTMLHost().createWindow(new HTMLWindowCreateOptions()));
		}

		Assert.isNull(new HTMLHost(false).createWindow(new HTMLWindowCreateOptions()));
		Assert.isNull(new HTMLHost(false).createWindow(null));

		for (host in [new HTMLHost(), new HTMLHost(true)])
		{
			try
			{
				host.createWindow(null);
				Assert.fail("nothing was thrown");
			}
			catch (error:TypeError)
			{
				Assert.equals(1009, error.errorID);
				Assert.equals("Error #1009: Cannot access a property or method of a null object reference.", error.message);
			}
		}
	}
	#end
}
