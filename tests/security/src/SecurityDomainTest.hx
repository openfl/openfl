package;

import openfl.system.SecurityDomain;
#if !flash
import openfl.display.Application;
import openfl.utils._internal.Lib;
#end
import utest.Assert;
import utest.Test;

class SecurityDomainTest extends Test
{
	public function test_currentDomain()
	{
		// TODO: Confirm functionality

		var exists = SecurityDomain.currentDomain;

		Assert.notNull(exists);
	}

	public function test_domainID()
	{
		// the form is AIR's
		var id = SecurityDomain.currentDomain.domainID;
		Assert.isTrue(~/^[0-9A-F]{64}$/.match(id));
		Assert.equals(id, SecurityDomain.currentDomain.domainID);

		#if !flash
		var application = Lib.application;
		Lib.application = null;
		// SHA-256 of nothing
		Assert.equals("E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855", SecurityDomain.currentDomain.domainID);
		var other = new Application();
		other.meta = new Map();
		Lib.application = other;
		Assert.equals("E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855", SecurityDomain.currentDomain.domainID);
		// SHA-256 of "abc", from the standard's own examples
		other.meta.set("packageName", "abc");
		Assert.equals("BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD", SecurityDomain.currentDomain.domainID);
		Lib.application = application;
		#end
	}
}
