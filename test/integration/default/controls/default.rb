chrony_conf_file = if os.redhat? || os.name == 'fedora'
                     '/etc/chrony.conf'
                   else
                     '/etc/chrony/chrony.conf'
                   end

chrony_service = if os.redhat? || os.name == 'fedora'
                   'chronyd'
                 else
                   'chrony'
                 end

chrony_conf_group = (os.redhat? && os.release.to_i >= 10) || os.name == 'amazon' ? 'chrony' : 'root'
chrony_conf_mode = (os.redhat? && os.release.to_i >= 10) || os.name == 'amazon' ? '0640' : '0600'

control 'chrony-client-01' do
  impact 1.0
  title 'chrony package is installed'
  desc 'The chrony package should be installed'

  describe package('chrony') do
    it { should be_installed }
  end
end

control 'chrony-client-02' do
  impact 1.0
  title 'chrony service is enabled and running'
  desc 'The chrony service should be enabled and running'

  describe service(chrony_service) do
    it { should be_enabled }
    it { should be_running }
  end
end

control 'chrony-client-03' do
  impact 1.0
  title 'chrony configuration file'
  desc 'The chrony configuration file should exist with correct ownership and content'

  describe file(chrony_conf_file) do
    it { should be_file }
    its('owner') { should eq 'root' }
    its('group') { should eq chrony_conf_group }
    its('mode') { should cmp chrony_conf_mode }
    its('content') { should match(/^server pool\.ntp\.org iburst/) }
    its('content') { should match(/^driftfile /) }
    its('content') { should match(/^maxjitter 0\.5$/) }
    its('content') { should match(/^reselectdist 0\.01$/) }
    its('content') { should match(/^stratumweight 0$/) }
    its('content') { should match(/^combinelimit 2$/) }
    its('content') { should match(/^corrtimeratio 4$/) }
    its('content') { should match(/^minsources 1$/) }
    its('content') { should match(/^log measurements statistics tracking$/) }
    its('content') { should_not match(/^allow/) }
  end
end
