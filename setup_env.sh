#!/usr/bin/env bash
set -e

# Resolve workspace directory regardless of where the script is called from
WS_DIR="$(cd "$(dirname "${BASH_SOURCE}")" && pwd)"
VENV_DIR="$WS_DIR/.venv"
ROS_DISTRO="${ROS_DISTRO:-jazzy}"

echo "Checking system prerequisites..."
sudo apt-get update
sudo apt-get install -y python3-venv python3-pip python3-vcstool python3-rosdep

# Initialize rosdep if not already initialized on a fresh machine
if [ ! -f "/etc/ros/rosdep/sources.list.d/20-default.list" ]; then
    echo "Initializing rosdep..."
    sudo rosdep init
fi
rosdep update

echo "Importing external repositories..."
if [ -f "$WS_DIR/dependencies.repos" ]; then
    mkdir -p "$WS_DIR/src"
    vcs import "$WS_DIR/src" < "$WS_DIR/dependencies.repos"
fi

echo "Creating python virtual environment..."
if [ ! -d "$VENV_DIR" ]; then
    python3 -m venv "$VENV_DIR" --system-site-packages
fi
# Prevent colcon from scanning the virtual environment
touch "$VENV_DIR/COLCON_IGNORE"

# Upgrade pip inside the venv
"$VENV_DIR/bin/pip" install --upgrade pip

echo "Installing pip dependencies..."
# 4a. Install workspace-level vendor overrides (e.g., future-fstrings for acados)
if [ -f "$WS_DIR/requirements.txt" ]; then
    echo "Installing root requirements.txt..."
    "$VENV_DIR/bin/pip" install -r "$WS_DIR/requirements.txt"
fi

# 4b. Recursively find and install all package-level requirements.txt files in src/
while IFS= read -r -d '' req_file; do
    echo "Installing $req_file..."
    "$VENV_DIR/bin/pip" install -r "$req_file"
done < <(find "$WS_DIR/src" -name "requirements.txt" -print0)

echo "Installing ROS2 dependencies via rosdep..."
# Source ROS 2 and activate venv so pip-mapped rosdep keys (like casadi-pip) install into .venv
source "/opt/ros/$ROS_DISTRO/setup.bash"
source "$VENV_DIR/bin/activate"

rosdep install --from-paths "$WS_DIR/src" --ignore-src -y -r

echo "Setup complete!"
echo "To build your workspace, run:"
echo "  source $VENV_DIR/bin/activate && colcon build --symlink-install"
