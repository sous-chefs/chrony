# frozen_string_literal: true
#
# Cookbook:: chrony
# Resource:: config
#
# Copyright:: 2020, Sous Chefs
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
require 'ipaddr'

unified_mode true
provides :chrony_config

property :peers, Hash, default: {}
property :makestep, [String, false], default: '1.0 3',
                                     callbacks: { 'must be a threshold and update limit or false' => proc { |v| v == false || v.match?(/\A\d+(?:\.\d+)? -?\d+\z/) } }
property :rtcsync, [true, false], default: true
property :minsources, Integer, callbacks: { 'must be positive' => :positive?.to_proc }
%i(maxjitter reselectdist stratumweight combinelimit).each do |setting|
  property setting, [Integer, Float], callbacks: { 'must be finite and nonnegative' => proc { |v| v.finite? && v >= 0 } }
end
property :corrtimeratio, [Integer, Float], callbacks: { 'must be positive' => proc { |v| v.finite? && v.positive? } }
property :maxdistance, [Integer, Float], callbacks: { 'must be positive' => proc { |v| v.finite? && v.positive? } }
property :maxupdateskew, [Integer, Float], callbacks: { 'must be positive' => proc { |v| v.finite? && v.positive? } }
property :port, Integer, callbacks: { 'must be a port or zero' => proc { |v| (0..65_535).cover?(v) } }
property :cmdport, Integer, callbacks: { 'must be a port or zero' => proc { |v| (0..65_535).cover?(v) } }
property :bindaddress, String, callbacks: {
  'must be an IP address' => proc do |address|
    next false if address.include?('/')
    IPAddr.new(address)
  rescue IPAddr::InvalidAddressError
    false
  end,
}
property :log_types, Array, default: [], callbacks: { 'must contain supported log categories' => proc { |v| (v - %w(measurements statistics tracking rtc refclocks tempcomp selection)).empty? } }
property :servers, Hash, default: { 'pool.ntp.org' => 'iburst' }
property :pools, Hash, default: {}
property :allow, Array, default: []
property :deny, Array, default: []
property :driftfile, String, default: lazy {
  platform_family?('rhel', 'fedora', 'amazon') ? '/var/lib/chrony/drift' : '/var/lib/chrony/chrony.drift'
}
property :log_dir, String, default: '/var/log/chrony'
property :config_group, String, regex: /\A[^:\s]+\z/
property :config_mode, String, regex: /\A0[0-7]{3}\z/
property :extra_config, Array, default: []

action :create do
  package 'chrony'

  directory new_resource.log_dir do
    owner chrony_user
    group chrony_user
    mode '0755'
    recursive true
    not_if { ::Dir.exist?(new_resource.log_dir) }
  end

  template chrony_conf_file do
    source 'chrony.conf.erb'
    cookbook 'chrony'
    owner 'root'
    group(new_resource.config_group || chrony_conf_group)
    mode(new_resource.config_mode || chrony_conf_mode)
    variables(
      peers: new_resource.peers,
      makestep: new_resource.makestep,
      rtcsync: new_resource.rtcsync,
      log_types: new_resource.log_types,
      tuning: %i(minsources maxdistance maxupdateskew port cmdport bindaddress
                 maxjitter reselectdist stratumweight combinelimit corrtimeratio).to_h { |key| [key, new_resource.public_send(key)] }.compact,
      servers: new_resource.servers,
      pools: new_resource.pools,
      allow: new_resource.allow,
      deny: new_resource.deny,
      driftfile: new_resource.driftfile,
      log_dir: new_resource.log_dir,
      extra_config: new_resource.extra_config
    )
    notifies :restart, "service[#{chrony_service_name}]", :delayed
  end

  directory '/run/chrony.d' do
    only_if { platform_family?('amazon') }
  end

  file '/run/chrony.d/.configured' do
    only_if { platform_family?('amazon') }
  end

  service chrony_service_name do
    supports restart: true, status: true, reload: true
    action [:enable, :start]
  end
end

action :delete do
  service chrony_service_name do
    action [:stop, :disable]
  end

  package 'chrony' do
    action :remove
  end

  file chrony_conf_file do
    action :delete
  end
end

action_class do
  include Chrony::Cookbook::Helpers
end
