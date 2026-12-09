import { useEffect, useRef, useState } from 'react';
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { Volume2, VolumeX } from 'lucide-react';
import { imageUrl } from './services/api.js';

function CinemaRoom3D({ room, backdrop, poster, seatZone, selectedSeats, taken, onToggleSeat, normalPrice = 0, premiumSurcharge = 0 }) {
  const lastRowZ = -3.72 + (room.rows.length - 1) * 1.48;
  const rearCameraLimit = lastRowZ + 0.95;
  const mountRef = useRef(null);
  const sceneStateRef = useRef(null);
  const toggleSeatRef = useRef(onToggleSeat);
  const tourActiveRef = useRef(false);
  const tourStartRef = useRef(0);
  const audioContextRef = useRef(null);
  const soundEnabledRef = useRef(false);
  const hoveredSeatRef = useRef('');
  const [webglError, setWebglError] = useState('');
  const [cameraView, setCameraView] = useState('auto');
  const [tourActive, setTourActive] = useState(false);
  const [tourCaption, setTourCaption] = useState('');
  const [soundEnabled, setSoundEnabled] = useState(false);
  const [hoveredSeat, setHoveredSeat] = useState('');
  useEffect(() => { toggleSeatRef.current = seat => { onToggleSeat(seat); playSeatSound(); }; }, [onToggleSeat]);
  useEffect(() => { soundEnabledRef.current = soundEnabled; }, [soundEnabled]);
  useEffect(() => { stopTour(); setCameraView('auto'); }, [seatZone.id]);
  useEffect(() => () => { audioContextRef.current?.close(); }, []);

  function playSeatSound() {
    const context = audioContextRef.current;
    if (!soundEnabledRef.current || !context) return;
    if (context.state === 'suspended') context.resume();
    const oscillator = context.createOscillator(); const gain = context.createGain();
    oscillator.type = 'sine'; oscillator.frequency.setValueAtTime(660, context.currentTime); oscillator.frequency.exponentialRampToValueAtTime(880, context.currentTime + 0.09);
    gain.gain.setValueAtTime(0.0001, context.currentTime); gain.gain.exponentialRampToValueAtTime(0.045, context.currentTime + 0.018); gain.gain.exponentialRampToValueAtTime(0.0001, context.currentTime + 0.2);
    oscillator.connect(gain); gain.connect(context.destination); oscillator.start(); oscillator.stop(context.currentTime + 0.21);
  }
  function toggleSeatSound() {
    if (!audioContextRef.current) { const AudioContextClass = window.AudioContext || window.webkitAudioContext; if (AudioContextClass) audioContextRef.current = new AudioContextClass(); }
    const context = audioContextRef.current;
    if (context?.state === 'suspended') context.resume();
    setSoundEnabled(current => !current);
  }

  function startTour() {
    if (!sceneStateRef.current?.cameraFocus) return;
    tourStartRef.current = performance.now(); tourActiveRef.current = true; setTourActive(true); setCameraView('auto');
  }
  function stopTour() { tourActiveRef.current = false; setTourActive(false); setTourCaption(''); }
  useEffect(() => { if (selectedSeats.length && tourActiveRef.current) stopTour(); }, [selectedSeats.join(',')]);

  useEffect(() => {
    const mount = mountRef.current;
    if (!mount) return undefined;
    let renderer;
    let frame = 0;
    let resizeObserver;
    try {
      const scene = new THREE.Scene();
      scene.background = new THREE.Color('#08090e');
      scene.fog = new THREE.Fog('#08090e', 18, 34);
      const camera = new THREE.PerspectiveCamera(46, 1, 0.1, 80);
      renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false, powerPreference: 'high-performance' });
      renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.6));
      renderer.outputColorSpace = THREE.SRGBColorSpace;
      renderer.toneMapping = THREE.ACESFilmicToneMapping;
      renderer.toneMappingExposure = 1.08;
      renderer.setClearColor('#08090e');
      renderer.domElement.className = 'cinema-3d-canvas';
      renderer.domElement.setAttribute('aria-label', 'Sala de cine 3D. Arrastra para girar, usa la rueda para acercar y selecciona una butaca.');
      renderer.domElement.setAttribute('role', 'img');
      mount.replaceChildren(renderer.domElement);

      scene.add(new THREE.HemisphereLight('#d9d4ce', '#100b0d', 0.78));
      const frontLight = new THREE.SpotLight('#fff0df', 48, 27, Math.PI / 3.4, 0.62, 1.65);
      frontLight.position.set(0, 6.8, -5.5); frontLight.target.position.set(0, 0.5, 1); scene.add(frontLight, frontLight.target);
      const leftLight = new THREE.PointLight('#b83243', 6.5, 16, 1.8); leftLight.position.set(-5.4, 3.1, 0.6); scene.add(leftLight);
      const rightLight = new THREE.PointLight('#58364e', 4.5, 16, 1.8); rightLight.position.set(5.4, 3.1, 0.6); scene.add(rightLight);
      const ceilingLight = new THREE.PointLight('#ead7c8', 12, 12, 1.7); ceilingLight.position.set(0, 6.5, 1.5); scene.add(ceilingLight);
      const filmHue = [...String(backdrop || poster || room.id)].reduce((value, character) => (value * 31 + character.charCodeAt(0)) >>> 0, 7) % 360;
      const screenBounce = new THREE.PointLight(new THREE.Color().setHSL(filmHue / 360, 0.52, 0.48), 1.7, 14, 2);
      screenBounce.position.set(0, 4.25, -5.85); scene.add(screenBounce);

      const floor = new THREE.Mesh(new THREE.PlaneGeometry(14, 18), new THREE.MeshStandardMaterial({ color: '#141216', roughness: 0.92, metalness: 0.02 }));
      floor.rotation.x = -Math.PI / 2; floor.position.set(0, -0.08, 0.4); scene.add(floor);
      const backWall = new THREE.Mesh(new THREE.BoxGeometry(14, 7, 0.35), new THREE.MeshStandardMaterial({ color: '#211017', roughness: 0.76 }));
      backWall.position.set(0, 3.35, -7.45); scene.add(backWall);
      const rearWall = new THREE.Mesh(new THREE.BoxGeometry(14, 7, 0.35), new THREE.MeshStandardMaterial({ color: '#1b1016', roughness: 0.82 }));
      rearWall.position.set(0, 3.35, 8.95); scene.add(rearWall);
      const entranceFrame = new THREE.Mesh(new RoundedBoxGeometry(3.1, 3.9, 0.25, 3, 0.08), new THREE.MeshStandardMaterial({ color: '#39212a', metalness: 0.26, roughness: 0.42 }));
      entranceFrame.position.set(0, 2.05, 8.72); scene.add(entranceFrame);
      const entranceDoors = new THREE.Mesh(new RoundedBoxGeometry(2.82, 3.65, 0.12, 3, 0.06), new THREE.MeshStandardMaterial({ color: '#170f15', roughness: 0.66, emissive: '#220912', emissiveIntensity: 0.28 }));
      entranceDoors.position.set(0, 1.98, 8.56); scene.add(entranceDoors);
      const exitSign = new THREE.Mesh(new RoundedBoxGeometry(1.02, 0.2, 0.09, 3, 0.04), new THREE.MeshBasicMaterial({ color: '#e85663' }));
      exitSign.position.set(0, 4.16, 8.46); scene.add(exitSign);
      const ceiling = new THREE.Mesh(new THREE.PlaneGeometry(14, 17), new THREE.MeshStandardMaterial({ color: '#100d13', roughness: 1, side: THREE.DoubleSide }));
      ceiling.rotation.x = Math.PI / 2; ceiling.position.set(0, 7, 0.5); scene.add(ceiling);
      const wallMaterial = new THREE.MeshStandardMaterial({ color: '#151316', roughness: 0.94, side: THREE.DoubleSide });
      const sideWallGeometry = new THREE.PlaneGeometry(17, 7);
      const leftWall = new THREE.Mesh(sideWallGeometry, wallMaterial); leftWall.rotation.y = Math.PI / 2; leftWall.position.set(-7, 3.35, 0.5); scene.add(leftWall);
      const rightWall = new THREE.Mesh(sideWallGeometry, wallMaterial); rightWall.rotation.y = -Math.PI / 2; rightWall.position.set(7, 3.35, 0.5); scene.add(rightWall);
      const acousticPanelGeometry = new RoundedBoxGeometry(0.14, 2.25, 0.76, 3, 0.06);
      const acousticPanelMaterials = ['#34232b', '#241a22', '#40232c'].map(color => new THREE.MeshStandardMaterial({ color, roughness: 0.91 }));
      for (const side of [-1, 1]) {
        for (let index = 0; index < 7; index += 1) {
          const panel = new THREE.Mesh(acousticPanelGeometry, acousticPanelMaterials[index % acousticPanelMaterials.length]);
          panel.position.set(side * 6.78, 3.25, -5.4 + index * 1.95); scene.add(panel);
        }
      }

      const frameMaterial = new THREE.MeshStandardMaterial({ color: '#292326', metalness: 0.35, roughness: 0.48, emissive: '#4c101a', emissiveIntensity: 0.24 });
      const screenFrame = new THREE.Mesh(new RoundedBoxGeometry(10.75, 5.98, 0.4, 4, 0.14), frameMaterial); screenFrame.position.set(0, 4.14, -7.03); scene.add(screenFrame);
      const screenMaterial = new THREE.MeshBasicMaterial({ color: '#240810', side: THREE.DoubleSide, toneMapped: false });
      const screen = new THREE.Mesh(new THREE.PlaneGeometry(10.15, 5.71), screenMaterial); screen.position.set(0, 4.14, -6.79); scene.add(screen);
      const curtainMaterial = new THREE.MeshStandardMaterial({ color: '#7a1427', roughness: 0.78, metalness: 0.03 });
      const curtainPleatGeometry = new THREE.CylinderGeometry(0.16, 0.23, 5.9, 10);
      for (const side of [-1, 1]) {
        for (let fold = 0; fold < 5; fold += 1) {
          const pleat = new THREE.Mesh(curtainPleatGeometry, curtainMaterial);
          pleat.position.set(side * (5.48 + fold * 0.14), 4.08, -6.48); scene.add(pleat);
        }
      }
      let sceneDisposed = false;
      const imagePaths = [...new Set([backdrop, poster].filter(Boolean))];
      const loader = new THREE.TextureLoader(); loader.setCrossOrigin('anonymous');
      const loadScreenImage = index => {
        if (index >= imagePaths.length || sceneDisposed) return;
        loader.load(imageUrl(imagePaths[index], index === 0 ? 'original' : 'w780'), texture => {
          if (sceneDisposed) { texture.dispose(); return; }
          const imageAspect = texture.image.width / texture.image.height; const screenAspect = 10.15 / 5.71;
          if (imageAspect > screenAspect) { texture.repeat.x = screenAspect / imageAspect; texture.offset.x = (1 - texture.repeat.x) / 2; }
          else { texture.repeat.y = imageAspect / screenAspect; texture.offset.y = (1 - texture.repeat.y) / 2; }
          texture.colorSpace = THREE.SRGBColorSpace; texture.anisotropy = renderer.capabilities.getMaxAnisotropy();
          screen.material.map = texture; screen.material.color.set('#ffffff'); screen.material.needsUpdate = true;
        }, undefined, () => loadScreenImage(index + 1));
      };
      loadScreenImage(0);

      const railGeometry = new RoundedBoxGeometry(0.12, 0.12, 15.8, 2, 0.05);
      const railMaterial = new THREE.MeshStandardMaterial({ color: '#5a2028', emissive: '#8b1725', emissiveIntensity: 0.42, roughness: 0.72 });
      for (const side of [-1, 1]) { const rail = new THREE.Mesh(railGeometry, railMaterial); rail.position.set(side * 5.8, 0.12, 0.4); scene.add(rail); }
      const stepGeometry = new RoundedBoxGeometry(11.3, 0.16, 0.34, 2, 0.05);
      const stepMaterial = new THREE.MeshStandardMaterial({ color: '#403037', roughness: 0.72, metalness: 0.08 });
      const aisleLightMaterial = new THREE.MeshStandardMaterial({ color: '#9a3440', emissive: '#ad1e2c', emissiveIntensity: 0.62, roughness: 0.65 });
      room.rows.forEach((_, index) => {
        const rowZ = -3.72 + index * 1.48; const elevation = index * 0.11;
        const step = new THREE.Mesh(stepGeometry, stepMaterial); step.position.set(0, elevation, rowZ - 0.68); scene.add(step);
        const edge = new THREE.Mesh(new RoundedBoxGeometry(10.8, 0.035, 0.06, 2, 0.02), aisleLightMaterial); edge.position.set(0, elevation + 0.1, rowZ - 0.48); scene.add(edge);
        const signCanvas = document.createElement('canvas'); signCanvas.width = 128; signCanvas.height = 80;
        const context = signCanvas.getContext('2d'); context.fillStyle = '#160d12'; context.fillRect(0, 0, 128, 80);
        context.strokeStyle = '#d72c40'; context.lineWidth = 6; context.strokeRect(4, 4, 120, 72);
        context.fillStyle = '#fff4ee'; context.font = 'bold 48px Arial'; context.textAlign = 'center'; context.textBaseline = 'middle'; context.fillText(room.rows[index], 64, 42);
        const signTexture = new THREE.CanvasTexture(signCanvas);
        for (const side of [-1, 1]) {
          const sign = new THREE.Mesh(new THREE.PlaneGeometry(0.52, 0.32), new THREE.MeshBasicMaterial({ map: signTexture, transparent: true, toneMapped: false }));
          sign.position.set(side * 6.48, 1.65 + elevation, rowZ); sign.rotation.y = side < 0 ? Math.PI / 2 : -Math.PI / 2; scene.add(sign);
        }
      });
      const carpetPixels = new Uint8Array(64 * 64 * 4);
      for (let i = 0; i < 64 * 64; i += 1) { const grain = Math.floor(Math.random() * 24); carpetPixels[i * 4] = 46 + grain; carpetPixels[i * 4 + 1] = 10 + Math.floor(grain * 0.35); carpetPixels[i * 4 + 2] = 22 + Math.floor(grain * 0.55); carpetPixels[i * 4 + 3] = 255; }
      const carpetTexture = new THREE.DataTexture(carpetPixels, 64, 64, THREE.RGBAFormat); carpetTexture.wrapS = THREE.RepeatWrapping; carpetTexture.wrapT = THREE.RepeatWrapping; carpetTexture.repeat.set(2, 12); carpetTexture.needsUpdate = true;
      const carpet = new THREE.Mesh(new THREE.PlaneGeometry(0.62, 15.7), new THREE.MeshStandardMaterial({ color: '#ffffff', map: carpetTexture, roughness: 0.98 }));
      carpet.rotation.x = -Math.PI / 2; carpet.position.set(0, -0.015, 0.4); scene.add(carpet);

      const seatGeometry = {
        back: new RoundedBoxGeometry(0.57, 0.72, 0.2, 5, 0.075), cushion: new RoundedBoxGeometry(0.57, 0.18, 0.53, 5, 0.07),
        arm: new RoundedBoxGeometry(0.14, 0.24, 0.48, 4, 0.045), base: new THREE.CylinderGeometry(0.085, 0.105, 0.18, 16),
        headrest: new RoundedBoxGeometry(0.37, 0.15, 0.08, 5, 0.04), armCup: new THREE.TorusGeometry(0.072, 0.012, 8, 24),
      };
      const fabricPixels = new Uint8Array(128 * 128 * 4);
      for (let y = 0; y < 128; y += 1) for (let x = 0; x < 128; x += 1) {
        const index = (y * 128 + x) * 4;
        const weave = ((x % 4 === 0 ? 7 : 0) + (y % 4 === 0 ? 5 : 0));
        const value = 204 + Math.floor(Math.random() * 35) - weave;
        fabricPixels[index] = value; fabricPixels[index + 1] = value; fabricPixels[index + 2] = value; fabricPixels[index + 3] = 255;
      }
      const seatFabricTexture = new THREE.DataTexture(fabricPixels, 128, 128, THREE.RGBAFormat);
      seatFabricTexture.wrapS = THREE.RepeatWrapping; seatFabricTexture.wrapT = THREE.RepeatWrapping;
      seatFabricTexture.repeat.set(2.5, 2.5); seatFabricTexture.colorSpace = THREE.SRGBColorSpace; seatFabricTexture.needsUpdate = true;
      const seatMaterials = {
        normal: new THREE.MeshStandardMaterial({ color: '#842832', map: seatFabricTexture, roughness: 0.88, metalness: 0.01 }),
        premium: new THREE.MeshStandardMaterial({ color: '#51252a', map: seatFabricTexture, roughness: 0.84, metalness: 0.01 }),
        selected: new THREE.MeshStandardMaterial({ color: '#d44350', map: seatFabricTexture, emissive: '#32080c', emissiveIntensity: 0.32, roughness: 0.8 }),
        taken: new THREE.MeshStandardMaterial({ color: '#242124', map: seatFabricTexture, roughness: 0.92 }),
        dim: new THREE.MeshStandardMaterial({ color: '#332d30', map: seatFabricTexture, roughness: 0.88 }),
      };
      const seatRefs = new Map(); const clickableMeshes = [];
      const aisleAfter = Math.floor(room.seatsPerRow / 2);
      room.rows.forEach((row, rowIndex) => {
        const rowZ = -3.72 + rowIndex * 1.48;
        const rowElevation = rowIndex * 0.11;
        for (let number = 1; number <= room.seatsPerRow; number += 1) {
          const id = `${row}${number}`; const group = new THREE.Group();
          const baseX = (number - (room.seatsPerRow + 1) / 2) * 0.76;
          const x = baseX + (number > aisleAfter ? 0.42 : 0);
          group.position.set(x, 0.1 + rowElevation, rowZ); group.userData.seatId = id;
          const back = new THREE.Mesh(seatGeometry.back, seatMaterials.normal); back.position.set(0, 0.58, 0.17); back.rotation.x = 0.085;
          const headrest = new THREE.Mesh(seatGeometry.headrest, seatMaterials.normal); headrest.position.set(0, 0.78, 0.287); headrest.rotation.x = 0.085;
          const cushion = new THREE.Mesh(seatGeometry.cushion, seatMaterials.normal); cushion.position.set(0, 0.29, -0.07);
          const base = new THREE.Mesh(seatGeometry.base, seatMaterials.normal); base.position.set(0, 0.14, 0.07);
          const leftArm = new THREE.Mesh(seatGeometry.arm, seatMaterials.normal); leftArm.position.set(-0.34, 0.36, 0.06);
          const rightArm = new THREE.Mesh(seatGeometry.arm, seatMaterials.normal); rightArm.position.set(0.34, 0.36, 0.06);
          const cupMaterial = new THREE.MeshStandardMaterial({ color: '#a79a8b', metalness: 0.78, roughness: 0.3 });
          const cup = new THREE.Mesh(seatGeometry.armCup, cupMaterial); cup.rotation.x = Math.PI / 2; cup.position.set(-0.34, 0.5, -0.11);
          const cupInner = new THREE.Mesh(new THREE.CylinderGeometry(0.061, 0.058, 0.025, 20), new THREE.MeshStandardMaterial({ color: '#171519', roughness: 0.55, metalness: 0.18 })); cupInner.position.set(-0.34, 0.49, -0.11);
          for (const part of [back, headrest, cushion, base, leftArm, rightArm, cup, cupInner]) { part.userData.seatId = id; group.add(part); clickableMeshes.push(part); }
          scene.add(group);
          seatRefs.set(id, { id, group, back, parts: [back, headrest, cushion, base, leftArm, rightArm], row, rowIndex, premium: room.premiumRows.includes(row), disabled: false, selected: false, taken: false });
        }
      });

      const raycaster = new THREE.Raycaster(); const pointer = new THREE.Vector2();
      const cameraFocus = { theta: 0, targetTheta: 0, phi: 1.25, targetPhi: 1.25, radius: 9.8, targetRadius: 9.8, target: new THREE.Vector3(0, 1.5, -0.45), desiredTarget: new THREE.Vector3(0, 1.5, -0.45), pov: false, povPosition: new THREE.Vector3(0, 1.4, 4), desiredPovPosition: new THREE.Vector3(0, 1.4, 4), povTarget: new THREE.Vector3(0, 4.1, -6.3), desiredPovTarget: new THREE.Vector3(0, 4.1, -6.3) };
      const tourStops = [
        { at: 0, caption: 'BIENVENIDO A CIN SEVEN', theta: 0.05, phi: 1.25, radius: 9.8, target: [0, 1.5, -0.45] },
        { at: 2.6, caption: 'RECORRE EL PASILLO', theta: 0, phi: 1.27, radius: 8.2, target: [0, 1.35, -0.35] },
        { at: 5.6, caption: 'PANTALLA 4K · SONIDO ENVOLVENTE', theta: 0, phi: 1.51, radius: 4.2, target: [0, 4.05, -6.1] },
        { at: 8.2, caption: 'ELIGE TU LUGAR FAVORITO', theta: 0, phi: 1.26, radius: 8.8, target: [0, 1.5, -0.4] },
      ];
      let captionIndex = 0;
      tourStartRef.current = performance.now(); tourActiveRef.current = true; setTourActive(true); setTourCaption(tourStops[0].caption);
      let isDragging = false; let dragged = false; let lastX = 0; let lastY = 0;
      const canvas = renderer.domElement;
      function onPointerDown(event) { if (tourActiveRef.current) { stopTour(); setCameraView('auto'); } if (cameraFocus.pov) { cameraFocus.pov = false; setCameraView('seats'); } isDragging = true; dragged = false; lastX = event.clientX; lastY = event.clientY; canvas.setPointerCapture(event.pointerId); }
      function onPointerMove(event) {
        if (isDragging) { const dx = event.clientX - lastX; const dy = event.clientY - lastY; if (Math.abs(dx) + Math.abs(dy) > 3) dragged = true; cameraFocus.targetTheta = THREE.MathUtils.clamp(cameraFocus.targetTheta - dx * 0.006, -1.12, 1.12); cameraFocus.targetPhi = THREE.MathUtils.clamp(cameraFocus.targetPhi + dy * 0.004, 0.88, 1.48); lastX = event.clientX; lastY = event.clientY; return; }
        const rect = canvas.getBoundingClientRect(); pointer.set(((event.clientX - rect.left) / rect.width) * 2 - 1, -((event.clientY - rect.top) / rect.height) * 2 + 1); raycaster.setFromCamera(pointer, camera);
        const hit = raycaster.intersectObjects(clickableMeshes, false)[0]; const seatId = hit?.object.userData.seatId || ''; const seat = seatRefs.get(seatId);
        const next = seat && !seat.disabled ? seatId : '';
        canvas.style.cursor = next ? 'pointer' : 'grab';
        if (hoveredSeatRef.current !== next) { hoveredSeatRef.current = next; setHoveredSeat(next); }
      }
      function onPointerUp(event) {
        if (!isDragging) return; isDragging = false;
        if (!dragged) { const rect = canvas.getBoundingClientRect(); pointer.set(((event.clientX - rect.left) / rect.width) * 2 - 1, -((event.clientY - rect.top) / rect.height) * 2 + 1); raycaster.setFromCamera(pointer, camera); const hit = raycaster.intersectObjects(clickableMeshes, false)[0]; const seatId = hit?.object.userData.seatId; const seat = seatRefs.get(seatId); if (seat && !seat.disabled) { toggleSeatRef.current(seatId); setCameraView('seat'); } }
      }
      function onWheel(event) { event.preventDefault(); if (cameraFocus.pov) { cameraFocus.pov = false; setCameraView('seats'); } cameraFocus.targetRadius = THREE.MathUtils.clamp(cameraFocus.targetRadius + Math.sign(event.deltaY) * 1.15, 5.7, 19); }
      function onPointerLeave() { if (!isDragging && hoveredSeatRef.current) { hoveredSeatRef.current = ''; setHoveredSeat(''); } }
      canvas.addEventListener('pointerdown', onPointerDown); canvas.addEventListener('pointermove', onPointerMove); canvas.addEventListener('pointerleave', onPointerLeave); canvas.addEventListener('pointerup', onPointerUp); canvas.addEventListener('pointercancel', onPointerUp); canvas.addEventListener('wheel', onWheel, { passive: false });

      function resize() { const width = mount.clientWidth || 1; const height = mount.clientHeight || 1; camera.aspect = width / height; camera.updateProjectionMatrix(); renderer.setSize(width, height, false); }
      resizeObserver = new ResizeObserver(resize); resizeObserver.observe(mount); resize();
      const currentPosition = new THREE.Vector3();
      const clock = new THREE.Clock();
      let screenDimming = 0;
      function animate() {
        frame = requestAnimationFrame(animate);
        if (tourActiveRef.current) {
          const elapsed = (performance.now() - tourStartRef.current) / 1000;
          if (elapsed >= tourStops[tourStops.length - 1].at + 1.1) {
            tourActiveRef.current = false; setTourActive(false); setTourCaption(''); setCameraView('overview');
          } else {
            let segment = 0;
            while (segment < tourStops.length - 2 && elapsed > tourStops[segment + 1].at) segment += 1;
            const from = tourStops[segment]; const to = tourStops[segment + 1];
            const progress = THREE.MathUtils.clamp((elapsed - from.at) / (to.at - from.at), 0, 1);
            const eased = progress * progress * (3 - 2 * progress);
            if (captionIndex !== segment) { captionIndex = segment; setTourCaption(from.caption); }
            cameraFocus.targetTheta = THREE.MathUtils.lerp(from.theta, to.theta, eased);
            cameraFocus.targetPhi = THREE.MathUtils.lerp(from.phi, to.phi, eased);
            cameraFocus.targetRadius = THREE.MathUtils.lerp(from.radius, to.radius, eased);
            cameraFocus.desiredTarget.set(THREE.MathUtils.lerp(from.target[0], to.target[0], eased), THREE.MathUtils.lerp(from.target[1], to.target[1], eased), THREE.MathUtils.lerp(from.target[2], to.target[2], eased));
          }
        }
        const easing = 1 - Math.exp(-4.8 * Math.min(0.05, clock.getDelta()));
        const tourTime = (performance.now() - tourStartRef.current) / 1000;
        const dimForScreen = tourActiveRef.current && tourTime >= 4.7 && tourTime < 8.15 ? 1 : 0;
        screenDimming += (dimForScreen - screenDimming) * easing;
        frontLight.intensity = 48 - screenDimming * 32;
        leftLight.intensity = 6.5 - screenDimming * 4;
        rightLight.intensity = 4.5 - screenDimming * 2.5;
        ceilingLight.intensity = 12 - screenDimming * 8;
        screenBounce.intensity = 1.7 + screenDimming * 2.4;
        for (const seat of seatRefs.values()) {
          const targetScale = seat.selected ? 1.075 : seat.id === hoveredSeatRef.current ? 1.045 : 1;
          const scale = seat.group.scale.x + (targetScale - seat.group.scale.x) * easing;
          seat.group.scale.setScalar(scale);
          const recline = seat.selected ? 0.12 : 0.085;
          seat.back.rotation.x += (recline - seat.back.rotation.x) * easing;
        }
        cameraFocus.radius += (cameraFocus.targetRadius - cameraFocus.radius) * easing;
        cameraFocus.theta += (cameraFocus.targetTheta - cameraFocus.theta) * easing;
        cameraFocus.phi += (cameraFocus.targetPhi - cameraFocus.phi) * easing;
        cameraFocus.target.lerp(cameraFocus.desiredTarget, easing);
        if (cameraFocus.pov) {
          cameraFocus.povPosition.lerp(cameraFocus.desiredPovPosition, easing); cameraFocus.povTarget.lerp(cameraFocus.desiredPovTarget, easing);
          camera.position.copy(cameraFocus.povPosition); camera.lookAt(cameraFocus.povTarget);
        } else {
          currentPosition.setFromSphericalCoords(cameraFocus.radius, cameraFocus.phi, cameraFocus.theta).add(cameraFocus.target);
        currentPosition.x = THREE.MathUtils.clamp(currentPosition.x, -6.55, 6.55); currentPosition.y = THREE.MathUtils.clamp(currentPosition.y, 0.42, 6.62); currentPosition.z = THREE.MathUtils.clamp(currentPosition.z, -6.35, rearCameraLimit);
          camera.position.copy(currentPosition); camera.lookAt(cameraFocus.target);
        }
        renderer.render(scene, camera);
      }
      sceneStateRef.current = { scene, cameraFocus, seatRefs, clickableMeshes, renderer, seatMaterials };
      animate(); setWebglError('');
      return () => {
        tourActiveRef.current = false;
        sceneDisposed = true;
        cancelAnimationFrame(frame); resizeObserver?.disconnect();
        canvas.removeEventListener('pointerdown', onPointerDown); canvas.removeEventListener('pointermove', onPointerMove); canvas.removeEventListener('pointerleave', onPointerLeave); canvas.removeEventListener('pointerup', onPointerUp); canvas.removeEventListener('pointercancel', onPointerUp); canvas.removeEventListener('wheel', onWheel);
      scene.traverse(object => { object.geometry?.dispose(); const materials = Array.isArray(object.material) ? object.material : object.material ? [object.material] : []; materials.forEach(material => { material.map?.dispose(); material.bumpMap?.dispose(); material.dispose(); }); });
        seatFabricTexture.dispose(); carpetTexture.dispose();
        renderer.dispose(); sceneStateRef.current = null;
      };
    } catch (error) {
      setWebglError('Este navegador no pudo abrir la vista 3D. Puedes seleccionar los asientos con la lista accesible.');
      return undefined;
    }
  }, [room.id, room.rows.join(','), room.seatsPerRow, room.premiumRows.join(','), backdrop, poster]);

  useEffect(() => {
    const state = sceneStateRef.current; if (!state) return;
    const { seatRefs, cameraFocus, seatMaterials } = state;
    for (const [id, seat] of seatRefs) {
      const outsideZone = seatZone.id !== 'all' && !seatZone.rows.includes(seat.row);
      const isTaken = taken.includes(id); seat.disabled = isTaken || outsideZone; seat.taken = isTaken; seat.selected = selectedSeats.includes(id);
      const material = isTaken ? 'taken' : selectedSeats.includes(id) ? 'selected' : outsideZone ? 'dim' : seat.premium ? 'premium' : 'normal';
      for (const part of seat.parts) part.material = seatMaterials[material];
    }
    if (cameraView === 'pov' && selectedSeats.length) {
      const seat = seatRefs.get(selectedSeats[selectedSeats.length - 1]);
      cameraFocus.pov = Boolean(seat);
      if (seat) {
        cameraFocus.desiredPovPosition.set(seat.group.position.x, 1.52 + seat.rowIndex * 0.11, seat.group.position.z + 0.28);
        cameraFocus.desiredPovTarget.set(0, 4.15, -6.25);
      }
    } else {
      cameraFocus.pov = false;
      if (cameraView === 'seat' && selectedSeats.length) {
      const seat = seatRefs.get(selectedSeats[selectedSeats.length - 1]);
      if (seat) { cameraFocus.targetTheta = 0.04; cameraFocus.targetPhi = 1.12; cameraFocus.desiredTarget.set(seat.group.position.x, 1.05 + seat.rowIndex * 0.11, seat.group.position.z); cameraFocus.targetRadius = 7.1; }
      } else if (cameraView === 'overview') {
      cameraFocus.targetTheta = 0.04; cameraFocus.targetPhi = 1.25; cameraFocus.desiredTarget.set(0, 1.5, -0.45); cameraFocus.targetRadius = 9.8;
      } else if (cameraView === 'screen') {
      cameraFocus.targetTheta = 0; cameraFocus.targetPhi = 1.49; cameraFocus.desiredTarget.set(0, 3.9, -2.2); cameraFocus.targetRadius = 12.8;
      } else if (cameraView === 'aisle') {
      cameraFocus.targetTheta = 0.04; cameraFocus.targetPhi = 1.25; cameraFocus.desiredTarget.set(0, 1.15, 1.5); cameraFocus.targetRadius = 11.4;
      } else if (cameraView === 'seats') {
      cameraFocus.targetTheta = 0.02; cameraFocus.targetPhi = 1.22; cameraFocus.desiredTarget.set(0, 1.35, -0.35); cameraFocus.targetRadius = Math.min(8.1, Math.max(6.8, rearCameraLimit + 0.35));
      } else if (seatZone.id === 'all') { cameraFocus.targetTheta = 0.04; cameraFocus.targetPhi = 1.25; cameraFocus.desiredTarget.set(0, 1.5, -0.45); cameraFocus.targetRadius = 9.8; }
      else {
        const rowIndexes = seatZone.rows.map(row => room.rows.indexOf(row));
        const avgIndex = rowIndexes.reduce((sum, index) => sum + index, 0) / Math.max(1, rowIndexes.length);
        cameraFocus.targetTheta = 0.02; cameraFocus.targetPhi = 1.22; cameraFocus.desiredTarget.set(0, 1.2 + avgIndex * 0.11, -3.62 + avgIndex * 1.48); cameraFocus.targetRadius = 7.8;
      }
    }
  }, [seatZone.id, seatZone.rows.join(','), selectedSeats.join(','), taken.join(','), room.id, cameraView, rearCameraLimit, hoveredSeat]);

  const previewSeat = hoveredSeat ? sceneStateRef.current?.seatRefs.get(hoveredSeat) : null;
  const previewPrice = previewSeat ? normalPrice + (previewSeat.premium ? premiumSurcharge : 0) : 0;

  return <div className="cinema-3d-shell">
    <div className="cinema-3d-stage">
      <div className="cinema-3d-mount" ref={mountRef}/>
      <div className="cinema-3d-hud"><span className="cinema-live-dot"/>CIN SEVEN · {room.name}<small>{room.format}</small></div>
      {previewSeat && <div className="cinema-seat-preview" aria-live="polite"><b>Fila {previewSeat.row} · Asiento {hoveredSeat.slice(1)}</b><span>{previewSeat.premium ? 'Preferente' : 'Sala general'} · {previewSeat.taken ? 'Ocupado' : previewSeat.selected ? 'En tu selección' : 'Disponible'}</span><strong>${previewPrice} MXN</strong></div>}
      <div className="cinema-camera-presets" role="group" aria-label="Perspectivas de cámara">
        {[['overview', 'Sala'], ['screen', 'Pantalla'], ['aisle', 'Pasillo'], ['seats', 'Butacas']].map(([view, label]) => <button key={view} type="button" className={cameraView === view ? 'active' : ''} aria-pressed={cameraView === view} onClick={() => { stopTour(); setCameraView(view); }}>{label}</button>)}
      </div>
      <button type="button" className={`cinema-sound-toggle${soundEnabled ? ' active' : ''}`} aria-pressed={soundEnabled} aria-label={soundEnabled ? 'Silenciar sonido al elegir asiento' : 'Activar sonido al elegir asiento'} onClick={toggleSeatSound}>{soundEnabled ? <Volume2 size={13}/> : <VolumeX size={13}/>}<span>{soundEnabled ? 'Sonido activo' : 'Sonido opcional'}</span></button>
      {selectedSeats.length > 0 && <button type="button" className={`cinema-seat-pov-button${cameraView === 'pov' ? ' active' : ''}`} aria-pressed={cameraView === 'pov'} onClick={() => { stopTour(); setCameraView(cameraView === 'pov' ? 'seats' : 'pov'); }}>{cameraView === 'pov' ? `Volver a butacas · ${selectedSeats[selectedSeats.length - 1]}` : `Ver desde ${selectedSeats[selectedSeats.length - 1]}`}</button>}
      {tourCaption && <div className="cinema-tour-caption" aria-live="polite">{tourCaption}</div>}
      <button type="button" className="cinema-tour-button" onClick={() => { if (tourActive) { stopTour(); setCameraView('overview'); } else startTour(); }}>{tourActive ? 'Saltar recorrido' : 'Ver recorrido'}</button>
      <div className="cinema-3d-tip"><span className="cinema-tip-desktop">ARRASTRA PARA GIRAR · RUEDA PARA ACERCAR</span><span className="cinema-tip-mobile">DESLIZA PARA EXPLORAR · TOCA UNA BUTACA</span></div>
      {webglError && <div className="cinema-3d-fallback"><strong>{webglError}</strong><div>{room.rows.flatMap(row => Array.from({ length: room.seatsPerRow }, (_, index) => { const id = `${row}${index + 1}`; const disabled = taken.includes(id) || (seatZone.id !== 'all' && !seatZone.rows.includes(row)); return <button key={id} disabled={disabled} className={`${selectedSeats.includes(id) ? 'selected ' : ''}${disabled ? 'disabled' : ''}`} onClick={() => !disabled && onToggleSeat(id)}>{id}</button>; }))}</div></div>}
    </div>
  </div>;
}

export default CinemaRoom3D;
