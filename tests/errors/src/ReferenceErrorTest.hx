package;

import openfl.errors.Error;
import openfl.errors.ReferenceError;
import utest.Assert;
import utest.Test;

class ReferenceErrorTest extends Test
{
	public function test_new_()
	{
		var referenceError = new ReferenceError();
		Assert.notNull(referenceError);
		Assert.isOfType(referenceError, Error);
	}

	public function test_name()
	{
		Assert.equals("ReferenceError", new ReferenceError().name);
	}

	public function test_message()
	{
		Assert.equals("", new ReferenceError().message);
		Assert.equals("boom", new ReferenceError("boom").message);
	}

	#if !flash
	// Flash's own ReferenceError takes only a message
	public function test_errorID()
	{
		Assert.equals(0, new ReferenceError().errorID);
		Assert.equals(1065, new ReferenceError("boom", 1065).errorID);
	}
	#end

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one
		Assert.equals("ReferenceError", Std.string(new ReferenceError()));
		Assert.equals("ReferenceError: boom", Std.string(new ReferenceError("boom")));
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new ReferenceError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, ReferenceError);
		Assert.equals("boom", caught.message);
	}
}
