# frozen_string_literal: true

require 'spec_helper'

describe 'chrony tuning' do
  platform 'ubuntu', '24.04'
  step_into :chrony_config
  let(:config) { '/etc/chrony/chrony.conf' }

  context 'with custom sources and clock settings' do
    recipe do
      chrony_config 'custom' do
        peers 'peer.example.org' => 'iburst'
        makestep '0.25 -1'
        rtcsync false
        minsources 3
        maxdistance 2.5
        port 0
        cmdport 323
        bindaddress '192.0.2.1'
        log_types %w(tracking statistics)
        maxupdateskew 100
      end
    end

    it 'renders selected settings once and suppresses disabled defaults' do
      ['peer peer.example.org iburst', 'makestep 0.25 -1', 'minsources 3', 'maxdistance 2.5',
       'port 0', 'cmdport 323', 'bindaddress 192.0.2.1', 'log tracking statistics', 'maxupdateskew 100'].each do |line|
        is_expected.to render_file(config).with_content(/^#{Regexp.escape(line)}$/)
      end
      is_expected.not_to render_file(config).with_content(/^rtcsync|^makestep 1/)
    end
  end

  context 'with defaults' do
    recipe { chrony_config 'default' }
    it 'keeps existing clock controls and rejects invalid options' do
      is_expected.to render_file(config).with_content(/^makestep 1\.0 3$/)
      is_expected.to render_file(config).with_content(/^rtcsync$/)
      resource = chef_run.find_resource(:chrony_config, 'default')
      { port: -1, cmdport: 65536, minsources: 0, maxdistance: -1, maxupdateskew: 0,
        makestep: 'oops', log_types: ['invalid'], bindaddress: 'invalid' }.each do |key, value|
        expect { resource.public_send(key, value) }.to raise_error(Chef::Exceptions::ValidationFailed)
      end
    end
  end
end
