package;

import openfl.errors.Error;
import openfl.errors.MemoryError;
import utest.Assert;
import utest.Test;

class MemoryErrorTest extends Test
{
	public function test_new_()
	{
		var memoryError = new MemoryError();
		Assert.notNull(memoryError);
		Assert.isOfType(memoryError, Error);
	}

	public function test_name()
	{
		// Flash Player names an instance of a flash.errors class "Error" (Ruffle's error_tostring_more test);
		// OpenFL's flash.errors classes give their own name, as EOFError and IOError do
		#if flash
		Assert.equals("Error", new MemoryError().name);
		#else
		Assert.equals("MemoryError", new MemoryError().name);
		#end
	}

	public function test_message()
	{
		Assert.equals("", new MemoryError().message);
		Assert.equals("boom", new MemoryError("boom").message);
	}

	public function test_errorID()
	{
		// Flash Player gives errorID 42 for new MemoryError("My Error", 42) (Ruffle's error_tostring_more test)
		Assert.equals(0, new MemoryError().errorID);
		Assert.equals(42, new MemoryError("My Error", 42).errorID);
	}

	public function test_toString()
	{
		#if flash
		Assert.equals("Error: My Error", Std.string(new MemoryError("My Error", 42)));
		#else
		Assert.equals("MemoryError", Std.string(new MemoryError()));
		Assert.equals("MemoryError: My Error", Std.string(new MemoryError("My Error", 42)));
		#end
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new MemoryError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, MemoryError);
		Assert.equals("boom", caught.message);
	}
}
