package;

#if !flash
import openfl.display3D.Context3DIndexBufferFormat;
#end
import utest.Assert;
import utest.Test;

class Context3DIndexBufferFormatTest extends Test
{
	public function test_strings()
	{
		#if flash
		Assert.pass();
		#else
		var format:Context3DIndexBufferFormat = "uint32";
		Assert.isTrue(format == UINT32);
		format = "uint16";
		Assert.isTrue(format == UINT16);
		var name:String = UINT32;
		Assert.equals("uint32", name);
		name = UINT16;
		Assert.equals("uint16", name);
		#end
	}
}
