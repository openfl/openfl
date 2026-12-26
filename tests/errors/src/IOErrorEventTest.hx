package;

import openfl.events.IOErrorEvent;
import utest.Assert;
import utest.Test;

class IOErrorEventTest extends Test
{
	public function test_constants()
	{
		// AIR 32's values
		Assert.equals("diskError", (IOErrorEvent.DISK_ERROR : String));
		Assert.equals("ioError", (IOErrorEvent.IO_ERROR : String));
		Assert.equals("networkError", (IOErrorEvent.NETWORK_ERROR : String));
		Assert.equals("verifyError", (IOErrorEvent.VERIFY_ERROR : String));
		#if ((haxe4 && sys) || air)
		Assert.equals("standardInputIoError", (IOErrorEvent.STANDARD_INPUT_IO_ERROR : String));
		#end
	}

	public function test_new_()
	{
		// as in AIR 32
		var ioErrorEvent = new IOErrorEvent(IOErrorEvent.IO_ERROR);
		Assert.isFalse(ioErrorEvent.bubbles);
		Assert.isFalse(ioErrorEvent.cancelable);
	}
}
