package;

import openfl.errors.Error;
import openfl.errors.UninitializedError;
import utest.Assert;
import utest.Test;

class UninitializedErrorTest extends Test
{
	public function test_new_()
	{
		var uninitializedError = new UninitializedError();
		Assert.notNull(uninitializedError);
		Assert.isOfType(uninitializedError, Error);
	}

	public function test_name()
	{
		Assert.equals("UninitializedError", new UninitializedError().name);
	}

	public function test_message()
	{
		Assert.equals("", new UninitializedError().message);
		Assert.equals("boom", new UninitializedError("boom").message);
	}

	public function test_errorID()
	{
		Assert.equals(0, new UninitializedError().errorID);
		Assert.equals(1014, new UninitializedError("boom", 1014).errorID);
	}

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one
		Assert.equals("UninitializedError", Std.string(new UninitializedError()));
		Assert.equals("UninitializedError: boom", Std.string(new UninitializedError("boom")));
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new UninitializedError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, UninitializedError);
		Assert.equals("boom", caught.message);
	}
}
