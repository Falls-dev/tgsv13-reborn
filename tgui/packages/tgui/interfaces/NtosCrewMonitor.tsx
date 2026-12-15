import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { type NTOSData, NtosWindow } from '../layouts/NtosWindow';

// The sensor list from SierraBay12 PR #5250, adapted to local suit telemetry.
type CrewReading = {
  ref: string;
  name: string;
  assignment?: string;
  area?: string;
  alert: BooleanLike;
  deceased: BooleanLike;
  oxydam?: number;
  toxdam?: number;
  burndam?: number;
  brutedam?: number;
};

export const NtosCrewMonitor = () => {
  const { data } = useBackend<NTOSData & { crewmembers: CrewReading[] }>();
  const [search, setSearch] = useState('');
  const [alertsOnly, setAlertsOnly] = useState(false);
  const { crewmembers = [] } = data;
  const query = search.trim().toLowerCase();
  const visibleCrew = crewmembers
    .filter(
      ({ alert, name, assignment, area }) =>
        (!alertsOnly || alert) &&
        [name, assignment, area].some((value) =>
          value?.toLowerCase().includes(query),
        ),
    )
    .sort((a, b) => Number(Boolean(b.alert)) - Number(Boolean(a.alert)));

  return (
    <NtosWindow title="Crew Monitor" width={590} height={640}>
      <NtosWindow.Content scrollable>
        <Section>
          <Stack align="center">
            <Stack.Item grow>
              <Input
                fluid
                placeholder="Filter by name, job, or location…"
                value={search}
                onChange={setSearch}
              />
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="heartbeat"
                selected={alertsOnly}
                onClick={() => setAlertsOnly(!alertsOnly)}
              >
                Alerts only
              </Button>
            </Stack.Item>
          </Stack>
        </Section>
        {!visibleCrew.length && (
          <NoticeBox info>
            {crewmembers.length
              ? 'No matching readings.'
              : 'No suit sensors in range.'}
          </NoticeBox>
        )}
        {visibleCrew.map((reading) => (
          <Section
            key={reading.ref}
            title={reading.name}
            buttons={
              <Box color={reading.alert ? 'bad' : 'good'}>
                {reading.deceased
                  ? 'Deceased'
                  : reading.alert
                    ? 'Medical alert'
                    : 'No alert'}
              </Box>
            }
          >
            <LabeledList>
              {!!reading.assignment && (
                <LabeledList.Item label="Job">
                  {reading.assignment}
                </LabeledList.Item>
              )}
              {!!reading.area && (
                <LabeledList.Item label="Location">
                  {reading.area}
                </LabeledList.Item>
              )}
              {reading.oxydam != null && (
                <LabeledList.Item label="Oxygen / Toxin">
                  {reading.oxydam} / {reading.toxdam}
                </LabeledList.Item>
              )}
              {reading.brutedam != null && (
                <LabeledList.Item label="Brute / Burn">
                  {reading.brutedam} / {reading.burndam}
                </LabeledList.Item>
              )}
            </LabeledList>
          </Section>
        ))}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
