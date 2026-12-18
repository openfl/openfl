package;

import openfl.errors.Error;
import openfl.errors.DefinitionError;
import utest.Assert;
import utest.Test;

class DefinitionErrorTest extends Test
{
	public function test_new_()
	{
		var definitionError = new DefinitionError();
		Assert.notNull(definitionError);
		Assert.isOfType(definitionError, Error);
	}

	public function test_name()
	{
		Assert.equals("DefinitionError", new DefinitionError().name);
	}

	public function test_message()
	{
		Assert.equals("", new DefinitionError().message);
		Assert.equals("boom", new DefinitionError("boom").message);
	}

	// Flash Player gives errorID 42 for new DefinitionError("My Error", 42) (Ruffle's error_tostring_more test)
	public function test_errorID()
	{
		Assert.equals(0, new DefinitionError().errorID);
		Assert.equals(1021, new DefinitionError("boom", 1021).errorID);
	}

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one
		Assert.equals("DefinitionError", Std.string(new DefinitionError()));
		Assert.equals("DefinitionError: boom", Std.string(new DefinitionError("boom")));
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new DefinitionError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, DefinitionError);
		Assert.equals("boom", caught.message);
	}
}
