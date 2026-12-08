/// @description Network Connection Check
var _needs_network = false;
with(o_job_queue){
	if(!job_queue_empty[JobQueue.http_actions]){
		_needs_network = true;
	}
}
if(_needs_network){
	global.network_connected = os_is_network_connected(network_connect_passive);
}
alarm[MasterAlarm.network_connection_check] = 10 * SECOND;