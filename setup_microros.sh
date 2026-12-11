#!/usr/bin/env bash

# source local workspace (make sure the micro_ros_setup package has been installed and built)
source install/local_setup.bash

# build the agent packages
ros2 run micro_ros_setup create_agent_ws.sh
ros2 run micro_ros_setup build_agent.sh
source install/local_setup.bash

# give user permission to access serial devices
sudo usermod -aG dialout $USER
